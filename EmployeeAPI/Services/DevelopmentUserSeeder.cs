using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using StaffSync.Context;
using StaffSync.Models;
using StaffSync.Interfaces;

namespace StaffSync.Services;

public sealed class DevelopmentUserSeeder(
    AppDbContext dbContext,
    IHRRepository hrRepository,
    IPasswordHasher<HR> hrPasswordHasher,
    IConfiguration configuration
)
{
    public async Task SeedAsync(CancellationToken cancellationToken)
    {
        await EnsureHRAsync(cancellationToken);
    }

    private async Task EnsureHRAsync(CancellationToken cancellationToken)
    {
        var email = RequiredConfiguration(
            "Authentication:DevelopmentUsers:Hr:Email"
        );
        var hr = await hrRepository.GetByEmailAsync(email, cancellationToken);
        if (hr is null)
        {
            // A renamed HR account should not cause a second admin to be seeded.
            if (await dbContext.HRs.AnyAsync(cancellationToken))
            {
                return;
            }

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

    private string RequiredConfiguration(string key) =>
        string.IsNullOrWhiteSpace(configuration[key])
            ? throw new InvalidOperationException(
                $"Missing required development setting '{key}'. Configure it with .NET user-secrets."
            )
            : configuration[key]!.Trim();
}
