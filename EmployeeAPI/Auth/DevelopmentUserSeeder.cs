using EmployeeAPI.Data;
using EmployeeAPI.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace EmployeeAPI.Auth;

public sealed class DevelopmentUserSeeder
{
    private readonly EmployeeDbContext _dbContext;
    private readonly IConfiguration _configuration;
    private readonly RoleManager<IdentityRole<Guid>> _roleManager;
    private readonly UserManager<ApplicationUser> _userManager;

    public DevelopmentUserSeeder(
        EmployeeDbContext dbContext,
        IConfiguration configuration,
        RoleManager<IdentityRole<Guid>> roleManager,
        UserManager<ApplicationUser> userManager
    )
    {
        _dbContext = dbContext;
        _configuration = configuration;
        _roleManager = roleManager;
        _userManager = userManager;
    }

    public async Task SeedAsync(CancellationToken cancellationToken)
    {
        await EnsureRoleAsync(AuthRoles.Hr);
        await EnsureRoleAsync(AuthRoles.Employee);

        var employeeId = Guid.Parse(
            RequiredConfiguration("Authentication:DevelopmentUsers:Employee:EmployeeId")
        );
        if (!await _dbContext.Employees.AnyAsync(
                employee => employee.Id == employeeId,
                cancellationToken
            ))
        {
            throw new InvalidOperationException(
                "The configured development employee account does not reference an existing employee."
            );
        }

        await EnsureUserAsync(
            email: RequiredConfiguration("Authentication:DevelopmentUsers:Hr:Email"),
            password: RequiredConfiguration("Authentication:DevelopmentUsers:Hr:Password"),
            role: AuthRoles.Hr,
            employeeId: null
        );
        await EnsureUserAsync(
            email: RequiredConfiguration("Authentication:DevelopmentUsers:Employee:Email"),
            password: RequiredConfiguration(
                "Authentication:DevelopmentUsers:Employee:Password"
            ),
            role: AuthRoles.Employee,
            employeeId
        );
    }

    private async Task EnsureRoleAsync(string roleName)
    {
        if (await _roleManager.RoleExistsAsync(roleName))
        {
            return;
        }

        var result = await _roleManager.CreateAsync(
            new IdentityRole<Guid> { Name = roleName }
        );
        EnsureSucceeded(result, $"creating role '{roleName}'");
    }

    private async Task EnsureUserAsync(
        string email,
        string password,
        string role,
        Guid? employeeId
    )
    {
        var normalizedEmail = email.Trim();
        var user = await _userManager.FindByEmailAsync(normalizedEmail);
        if (user is null)
        {
            user = new ApplicationUser
            {
                UserName = normalizedEmail,
                Email = normalizedEmail,
                EmailConfirmed = true,
                EmployeeId = employeeId,
            };
            var createResult = await _userManager.CreateAsync(user, password);
            EnsureSucceeded(createResult, $"creating the development {role} account");
        }
        else if (user.EmployeeId != employeeId)
        {
            user.EmployeeId = employeeId;
            var updateResult = await _userManager.UpdateAsync(user);
            EnsureSucceeded(updateResult, $"updating the development {role} account");
        }

        if (!await _userManager.IsInRoleAsync(user, role))
        {
            var roleResult = await _userManager.AddToRoleAsync(user, role);
            EnsureSucceeded(roleResult, $"assigning role '{role}'");
        }
    }

    private string RequiredConfiguration(string key)
    {
        return _configuration[key]
            ?? throw new InvalidOperationException(
                $"Missing required development setting '{key}'. Configure it with .NET user-secrets."
            );
    }

    private static void EnsureSucceeded(
        IdentityResult result,
        string operation
    )
    {
        if (result.Succeeded)
        {
            return;
        }

        var errors = string.Join(
            "; ",
            result.Errors.Select(error => $"{error.Code}: {error.Description}")
        );
        throw new InvalidOperationException(
            $"Identity setup failed while {operation}: {errors}"
        );
    }
}
