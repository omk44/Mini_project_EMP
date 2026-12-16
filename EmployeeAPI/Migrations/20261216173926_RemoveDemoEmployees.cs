using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace StaffSync.Migrations;

public partial class RemoveDemoEmployees : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        // Remove only the original passwordless examples on new installations.
        // Preserve existing accounts and all HR-created employees on upgrade.
        migrationBuilder.Sql("""
            DELETE FROM Employees
            WHERE CreatedByHRId IS NULL AND PasswordHash IS NULL AND (
                (Id = '00000000-0000-4000-8000-000000000001' AND Email = 'rahul@example.test') OR
                (Id = '00000000-0000-4000-8000-000000000002' AND Email = 'amit@example.test') OR
                (Id = '00000000-0000-4000-8000-000000000003' AND Email = 'jay@example.test')
            );
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        // Rolling back should not create employee accounts.
    }
}
