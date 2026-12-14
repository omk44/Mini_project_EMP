using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace StaffSync.Migrations
{
    /// <inheritdoc />
    public partial class StaffSyncInitialSchema : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(
                """
                CREATE TABLE IF NOT EXISTS "Employees" (
                    "Id" TEXT NOT NULL CONSTRAINT "PK_Employees" PRIMARY KEY,
                    "FullName" TEXT NOT NULL,
                    "Email" TEXT COLLATE NOCASE NOT NULL,
                    "MobileNumber" TEXT NOT NULL,
                    "Department" TEXT NOT NULL,
                    "Designation" TEXT NOT NULL,
                    "JoiningDate" TEXT NOT NULL,
                    "IsActive" INTEGER NOT NULL
                );

                ALTER TABLE "Employees" ADD COLUMN "CreatedByHRId" TEXT NULL;
                ALTER TABLE "Employees" ADD COLUMN "PasswordHash" TEXT NULL;

                INSERT OR IGNORE INTO "Employees"
                    ("Id", "FullName", "Email", "MobileNumber", "Department",
                     "Designation", "JoiningDate", "IsActive")
                VALUES
                    ('00000000-0000-4000-8000-000000000001', 'Rahul', 'rahul@example.test',
                     '0000000001', 'Human Resources', 'HR Associate', '2024-01-15', 1),
                    ('00000000-0000-4000-8000-000000000002', 'Amit', 'amit@example.test',
                     '0000000002', 'Engineering', 'Software Engineer', '2024-02-01', 1),
                    ('00000000-0000-4000-8000-000000000003', 'Jay', 'jay@example.test',
                     '0000000003', 'Operations', 'Operations Associate', '2024-03-01', 1);

                CREATE TABLE IF NOT EXISTS "HRs" (
                    "Id" TEXT NOT NULL CONSTRAINT "PK_HRs" PRIMARY KEY,
                    "FullName" TEXT NOT NULL,
                    "Email" TEXT COLLATE NOCASE NOT NULL,
                    "MobileNumber" TEXT NOT NULL,
                    "PasswordHash" TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS "AspNetUsers" (
                    "Id" TEXT NOT NULL PRIMARY KEY,
                    "EmployeeId" TEXT NULL,
                    "Email" TEXT NULL,
                    "PasswordHash" TEXT NULL
                );
                CREATE TABLE IF NOT EXISTS "AspNetRoles" (
                    "Id" TEXT NOT NULL PRIMARY KEY,
                    "Name" TEXT NULL
                );
                CREATE TABLE IF NOT EXISTS "AspNetUserRoles" (
                    "UserId" TEXT NOT NULL,
                    "RoleId" TEXT NOT NULL,
                    PRIMARY KEY ("UserId", "RoleId")
                );

                INSERT OR IGNORE INTO "HRs"
                    ("Id", "FullName", "Email", "MobileNumber", "PasswordHash")
                SELECT users."Id", 'HR Administrator', users."Email",
                       '0000000000', users."PasswordHash"
                FROM "AspNetUsers" AS users
                INNER JOIN "AspNetUserRoles" AS userRoles
                    ON userRoles."UserId" = users."Id"
                INNER JOIN "AspNetRoles" AS roles
                    ON roles."Id" = userRoles."RoleId"
                WHERE UPPER(roles."Name") = 'HR'
                  AND users."PasswordHash" IS NOT NULL
                  AND users."Email" IS NOT NULL;

                UPDATE "Employees"
                SET "PasswordHash" = (
                    SELECT users."PasswordHash"
                    FROM "AspNetUsers" AS users
                    INNER JOIN "AspNetUserRoles" AS userRoles
                        ON userRoles."UserId" = users."Id"
                    INNER JOIN "AspNetRoles" AS roles
                        ON roles."Id" = userRoles."RoleId"
                    WHERE users."EmployeeId" = "Employees"."Id"
                      AND UPPER(roles."Name") = 'EMPLOYEE'
                      AND users."PasswordHash" IS NOT NULL
                    LIMIT 1
                )
                WHERE EXISTS (
                    SELECT 1
                    FROM "AspNetUsers" AS users
                    INNER JOIN "AspNetUserRoles" AS userRoles
                        ON userRoles."UserId" = users."Id"
                    INNER JOIN "AspNetRoles" AS roles
                        ON roles."Id" = userRoles."RoleId"
                    WHERE users."EmployeeId" = "Employees"."Id"
                      AND UPPER(roles."Name") = 'EMPLOYEE'
                      AND users."PasswordHash" IS NOT NULL
                );

                CREATE UNIQUE INDEX IF NOT EXISTS "IX_Employees_Email"
                    ON "Employees" ("Email");
                CREATE INDEX IF NOT EXISTS "IX_Employees_CreatedByHRId"
                    ON "Employees" ("CreatedByHRId");
                CREATE UNIQUE INDEX IF NOT EXISTS "IX_HRs_Email"
                    ON "HRs" ("Email");

                DROP TABLE IF EXISTS "AspNetRoleClaims";
                DROP TABLE IF EXISTS "AspNetUserClaims";
                DROP TABLE IF EXISTS "AspNetUserLogins";
                DROP TABLE IF EXISTS "AspNetUserRoles";
                DROP TABLE IF EXISTS "AspNetUserTokens";
                DROP TABLE IF EXISTS "AspNetRoles";
                DROP TABLE IF EXISTS "AspNetUsers";
                """
            );
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            throw new NotSupportedException(
                "The StaffSync schema migration cannot be rolled back because it removes legacy Identity tables."
            );
        }
    }
}
