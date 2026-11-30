-- Supabase schema for the mini CRM. Run it once in the Supabase SQL editor.
-- The table definitions come from web/prisma/schema.prisma. Change that file first, then update this one.
--
-- Access: only the CRM server reads and writes, through the direct Postgres connection (DATABASE_URL).
-- Row-level security is on for every table and no policy exists, so the Supabase public API
-- (anon and authenticated keys) can read and write nothing. Contacts and login data are private.
--
-- The script runs in one transaction. If a table or type already exists, nothing changes.
-- It does not touch the older parents and signals tables.

begin;

-- CreateEnum
CREATE TYPE "Level" AS ENUM ('PARENT', 'BUSINESS', 'PLANT');

-- CreateEnum
CREATE TYPE "Result" AS ENUM ('NO_REPLY', 'REPLY', 'MEETING');

-- CreateEnum
CREATE TYPE "Angle" AS ENUM ('OSHA', 'CONTROL');

-- CreateTable
CREATE TABLE "Company" (
    "id" TEXT NOT NULL,
    "level" "Level" NOT NULL,
    "name" TEXT NOT NULL,
    "legalName" TEXT,
    "parentId" TEXT,
    "rootId" TEXT,
    "rank" INTEGER,
    "city" TEXT,
    "state" TEXT,
    "naics" TEXT,
    "plantCount" INTEGER NOT NULL DEFAULT 0,
    "stateCount" INTEGER NOT NULL DEFAULT 0,
    "seriousPlants" INTEGER NOT NULL DEFAULT 0,
    "machinePlants" INTEGER NOT NULL DEFAULT 0,
    "integrityPlants" INTEGER NOT NULL DEFAULT 0,
    "epaPlants" INTEGER NOT NULL DEFAULT 0,
    "osha" BOOLEAN NOT NULL DEFAULT false,
    "machine" BOOLEAN NOT NULL DEFAULT false,
    "integrity" BOOLEAN NOT NULL DEFAULT false,
    "epa" BOOLEAN NOT NULL DEFAULT false,
    "startWith" TEXT,
    "reviewNote" TEXT,
    "industry" TEXT,
    "emailGroup" "Angle",
    "startPlantId" TEXT,
    "frsId" TEXT,
    "epaQuarters" INTEGER NOT NULL DEFAULT 0,
    "epaFindings" JSONB,
    "epaSnc" TEXT,
    "epaOpen" BOOLEAN NOT NULL DEFAULT false,
    "profile" JSONB,
    "closedNote" TEXT,

    CONSTRAINT "Company_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Inspection" (
    "id" TEXT NOT NULL,
    "activityNr" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "openDate" TEXT NOT NULL,
    "estabName" TEXT NOT NULL,
    "address" TEXT,
    "standards" TEXT[],
    "seriousItems" INTEGER NOT NULL,
    "penalty" INTEGER NOT NULL,

    CONSTRAINT "Inspection_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Contact" (
    "id" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "rootId" TEXT NOT NULL,
    "firstName" TEXT NOT NULL,
    "lastName" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "title" TEXT,
    "email" TEXT,
    "emailStatus" TEXT,
    "linkedin" TEXT,
    "location" TEXT,
    "plantMatch" TEXT,
    "source" TEXT,
    "checkedOn" TIMESTAMP(3),
    "warning" TEXT,

    CONSTRAINT "Contact_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Activity" (
    "id" TEXT NOT NULL,
    "companyId" TEXT NOT NULL,
    "contactId" TEXT,
    "result" "Result" NOT NULL,
    "angle" "Angle" NOT NULL,
    "note" TEXT,
    "userEmail" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Activity_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "emailVerified" BOOLEAN NOT NULL DEFAULT false,
    "image" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "User_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Session" (
    "id" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "token" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    "ipAddress" TEXT,
    "userAgent" TEXT,
    "userId" TEXT NOT NULL,

    CONSTRAINT "Session_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AuthAccount" (
    "id" TEXT NOT NULL,
    "accountId" TEXT NOT NULL,
    "providerId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "accessToken" TEXT,
    "refreshToken" TEXT,
    "idToken" TEXT,
    "accessTokenExpiresAt" TIMESTAMP(3),
    "refreshTokenExpiresAt" TIMESTAMP(3),
    "scope" TEXT,
    "password" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AuthAccount_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Verification" (
    "id" TEXT NOT NULL,
    "identifier" TEXT NOT NULL,
    "value" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Verification_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "Company_rank_key" ON "Company"("rank");

-- CreateIndex
CREATE INDEX "Company_parentId_idx" ON "Company"("parentId");

-- CreateIndex
CREATE INDEX "Company_rootId_idx" ON "Company"("rootId");

-- CreateIndex
CREATE INDEX "Company_level_idx" ON "Company"("level");

-- CreateIndex
CREATE INDEX "Inspection_companyId_idx" ON "Inspection"("companyId");

-- CreateIndex
CREATE INDEX "Contact_rootId_idx" ON "Contact"("rootId");

-- CreateIndex
CREATE INDEX "Activity_companyId_idx" ON "Activity"("companyId");

-- CreateIndex
CREATE UNIQUE INDEX "User_email_key" ON "User"("email");

-- CreateIndex
CREATE UNIQUE INDEX "Session_token_key" ON "Session"("token");

-- AddForeignKey
ALTER TABLE "Company" ADD CONSTRAINT "Company_parentId_fkey" FOREIGN KEY ("parentId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Inspection" ADD CONSTRAINT "Inspection_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Contact" ADD CONSTRAINT "Contact_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Activity" ADD CONSTRAINT "Activity_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Activity" ADD CONSTRAINT "Activity_contactId_fkey" FOREIGN KEY ("contactId") REFERENCES "Contact"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Session" ADD CONSTRAINT "Session_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AuthAccount" ADD CONSTRAINT "AuthAccount_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Row-level security: on for every table, with no policies.
alter table "Company" enable row level security;
alter table "Inspection" enable row level security;
alter table "Contact" enable row level security;
alter table "Activity" enable row level security;
alter table "User" enable row level security;
alter table "Session" enable row level security;
alter table "AuthAccount" enable row level security;
alter table "Verification" enable row level security;

-- Also remove the table grants that Supabase gives to the public API roles.
revoke all on table
  "Company", "Inspection", "Contact", "Activity", "User", "Session", "AuthAccount", "Verification"
from anon, authenticated;

commit;
