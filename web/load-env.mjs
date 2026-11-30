// Reads the one settings file, .env.local at the repository root. The search goes up from web/,
// so a worktree under .worktrees/ finds the file of the main checkout. Values that are already set win.
import fs from "node:fs";
import path from "node:path";
import { config } from "dotenv";

for (let dir = import.meta.dirname; ; dir = path.dirname(dir)) {
  const file = path.join(dir, ".env.local");
  if (fs.existsSync(file)) {
    config({ path: file, quiet: true });
    break;
  }
  if (path.dirname(dir) === dir) break; // no file: use the variables of the host
}
