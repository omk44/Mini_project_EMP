using Microsoft.AspNetCore.Identity;
using StaffSync.Models;
using StaffSync.Interfaces;

namespace StaffSync.Services;

public sealed class DevelopmentUserSeeder(
    IHRRepository hrRepository,
    IEmployeeRepository employeeRepository,
    IPasswordHasher<HR> hrPasswordHasher,
    IPasswordHasher<Employee> employeePasswordHasher,
    IConfiguration configuration
)
{
    public async Task SeedAsync(CancellationToken cancellationToken)
    {
        await EnsureHRAsync(cancellationToken);
        await EnsureEmployeeAsync(cancellationToken);
    }

    private async Task EnsureHRAsync(CancellationToken cancellationToken)
    {
        var email = RequiredConfiguration(
            "Authentication:DevelopmentUsers:Hr:Email"
        );
        var hr = await hrRepository.GetByEmailAsync(email, cancellationToken);
        if (hr is null)
        {
            hr = new HR
            {
                Id = Guid.NewGuid(),
                FullName = configuration[
                    "Authentication:DevelopmentUsers:Hr:FullName"
                ] ?? "HR Administrator",
                Email = email,
                MobileNumber = configuration[
                    "Authentication:DevelopmentUsers:Hr:MobileNumber"
                ] ?? "0000000000",
            };
            hr.PasswordHash = hrPasswordHasher.HashPassword(
                hr,
                RequiredConfiguration("Authentication:DevelopmentUsers:Hr:Password")
            );
            await hrRepository.AddAsync(hr, cancellationToken);
            await hrRepository.SaveChangesAsync(cancellationToken);
            return;
        }

        if (string.IsNullOrEmpty(hr.PasswordHash))
        {
            hr.PasswordHash = hrPasswordHasher.HashPassword(
                hr,
                RequiredConfiguration("Authentication:DevelopmentUsers:Hr:Password")
            );
            await hrRepository.SaveChangesAsync(cancellationToken);
        }
    }

    private async Task EnsureEmployeeAsync(CancellationToken cancellationToken)
    {
        if (
            !Guid.TryParse(
                RequiredConfiguration(
                    "Authentication:DevelopmentUsers:Employee:EmployeeId"
                ),
                out var employeeId
            )
        )
        {
            throw new InvalidOperationException(
                "The configured development employee ID is invalid."
            );
        }

        var employee = await employeeRepository.GetByIdAsync(
            employeeId,
            cancellationToken
        );
        if (employee is null)
        {
            throw new InvalidOperationException(
                "The configured development employee account does not reference an existing employee."
            );
        }

        if (string.IsNullOrEmpty(employee.PasswordHash))
        {
            employee.PasswordHash = employeePasswordHasher.HashPassword(
                employee,
                RequiredConfiguration(
                    "Authentication:DevelopmentUsers:Employee:Password"
                )
            );
            await employeeRepository.SaveChangesAsync(cancellationToken);
        }
    }

    private string RequiredConfiguration(string key) =>
        string.IsNullOrWhiteSpace(configuration[key])
            ? throw new InvalidOperationException(
                $"Missing required development setting '{key}'. Configure it with .NET user-secrets."
            )
            : configuration[key]!.Trim();
}
