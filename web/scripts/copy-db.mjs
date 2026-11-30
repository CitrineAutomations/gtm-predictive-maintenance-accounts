// Copies the CRM data from one Postgres database to another, for example from the local database to Supabase.
// Usage: SOURCE_DATABASE_URL=... TARGET_DATABASE_URL=... node scripts/copy-db.mjs
// Run supabase/schema.sql on the target first. The target tables must be empty.
// All rows go in one transaction. Login sessions are not copied, so sign in again after the move.
import pg from "pg";

// Parents come before the rows that point at them.
const TABLES = ["Company", "Inspection", "Contact", "Activity", "User", "AuthAccount", "Verification"];
const { SOURCE_DATABASE_URL: from, TARGET_DATABASE_URL: to } = process.env;
if (!from || !to) throw new Error("Set SOURCE_DATABASE_URL and TARGET_DATABASE_URL");

const source = new pg.Client({ connectionString: from });
const target = new pg.Client({ connectionString: to });
await source.connect();
await target.connect();
await source.query("set default_transaction_read_only = on");

const rows = async (db, table) =>
  (await db.query(`select to_jsonb(t) as row from "${table}" t order by id`)).rows.map((r) => r.row);

try {
  await target.query("begin");
  for (const table of TABLES) {
    const { n } = (await target.query(`select count(*)::int as n from "${table}"`)).rows[0];
    if (n) throw new Error(`The target table ${table} already holds ${n} rows. Nothing was copied.`);
  }
  for (const table of TABLES) {
    const data = await rows(source, table);
    // Companies point at companies: parents first, then businesses, then plants.
    const order = { PARENT: 0, BUSINESS: 1, PLANT: 2 };
    if (table === "Company") data.sort((a, b) => order[a.level] - order[b.level]);
    for (let i = 0; i < data.length; i += 200) {
      await target.query(`insert into "${table}" select * from jsonb_populate_recordset(null::"${table}", $1::jsonb)`, [
        JSON.stringify(data.slice(i, i + 200)),
      ]);
    }
    const copied = await rows(target, table);
    const key = (list) => JSON.stringify([...list].sort((a, b) => a.id.localeCompare(b.id)));
    if (key(copied) !== key(data)) throw new Error(`${table} differs after the copy. Nothing was copied.`);
    console.log(`${table}: ${data.length} rows copied and checked`);
  }
  await target.query("commit");
  console.log("Done");
} catch (error) {
  await target.query("rollback");
  console.error(error.message);
  process.exitCode = 1;
} finally {
  await source.end();
  await target.end();
}
