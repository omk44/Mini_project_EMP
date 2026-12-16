using Microsoft.AspNetCore.Identity;
using StaffSync.Constants;
using StaffSync.DTOs.Auth;
using StaffSync.Interfaces;
using StaffSync.Models;

namespace StaffSync.Services;

public sealed class AuthService(
    IHRRepository hrRepository,
    IEmployeeRepository employeeRepository,
    IPasswordHasher<HR> hrPasswordHasher,
    IPasswordHasher<Employee> employeePasswordHasher,
    ITokenService tokenService
) : IAuthService
{
    public async Task<LoginResponse?> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken
    )
    {
        var email = NormalizeEmail(request.Email);
        var hr = await hrRepository.GetByEmailAsync(email, cancellationToken);
        if (hr is not null)
        {
            var result = hrPasswordHasher.VerifyHashedPassword(
                hr,
                hr.PasswordHash,
                request.Password
            );
            if (result == PasswordVerificationResult.Failed)
            {
                return null;
            }
            if (result == PasswordVerificationResult.SuccessRehashNeeded)
            {
                hr.PasswordHash = hrPasswordHasher.HashPassword(hr, request.Password);
                await hrRepository.SaveChangesAsync(cancellationToken);
            }

            return await tokenService.CreateTokenAsync(hr.Id, hr.Email, AccountTypes.HR, cancellationToken);
        }

        var employee = await employeeRepository.GetByEmailAsync(
            email,
            cancellationToken
        );
        if (
            employee is null
            || !employee.IsActive
            || string.IsNullOrEmpty(employee.PasswordHash)
        )
        {
            return null;
        }

        var passwordResult = employeePasswordHasher.VerifyHashedPassword(
            employee,
            employee.PasswordHash,
            request.Password
        );
        if (passwordResult == PasswordVerificationResult.Failed)
        {
            return null;
        }
        if (passwordResult == PasswordVerificationResult.SuccessRehashNeeded)
        {
            employee.PasswordHash = employeePasswordHasher.HashPassword(
                employee,
                request.Password
            );
            await employeeRepository.SaveChangesAsync(cancellationToken);
        }

        return await tokenService.CreateTokenAsync(
            employee.Id,
            employee.Email,
            AccountTypes.Employee,
            cancellationToken
        );
    }

    private static string NormalizeEmail(string email) =>
        email.Trim().ToLowerInvariant();
}
