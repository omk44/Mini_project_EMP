using Microsoft.EntityFrameworkCore;
using StaffSync.Context;
using StaffSync.Models;
using StaffSync.Interfaces;

namespace StaffSync.Repositories;

public sealed class EmployeeRepository(AppDbContext dbContext)
    : IEmployeeRepository
{
    public async Task<IReadOnlyList<Employee>> GetAllAsync(
        CancellationToken cancellationToken
    ) =>
        await dbContext
            .Employees.AsNoTracking()
            .OrderBy(employee => employee.FullName)
            .ToListAsync(cancellationToken);

    public Task<Employee?> GetByIdAsync(
        Guid id,
        CancellationToken cancellationToken
    ) =>
        dbContext.Employees.FirstOrDefaultAsync(
            employee => employee.Id == id,
            cancellationToken
        );

    public Task<Employee?> GetByEmailAsync(
        string email,
        CancellationToken cancellationToken
    ) =>
        dbContext.Employees.FirstOrDefaultAsync(
            employee => employee.Email == email,
            cancellationToken
        );

    public Task<bool> EmailExistsAsync(
        string email,
        Guid? excludedId,
        CancellationToken cancellationToken
    ) =>
        dbContext.Employees.AnyAsync(
            employee =>
                employee.Email == email
                && (excludedId == null || employee.Id != excludedId),
            cancellationToken
        );

    public async Task AddAsync(
        Employee employee,
        CancellationToken cancellationToken
    ) => await dbContext.Employees.AddAsync(employee, cancellationToken);

    public async Task<bool> DeleteAsync(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        var employee = await dbContext.Employees.FirstOrDefaultAsync(
            item => item.Id == id,
            cancellationToken
        );
        if (employee is null)
        {
            return false;
        }

        dbContext.Employees.Remove(employee);
        await dbContext.SaveChangesAsync(cancellationToken);
        return true;
    }

    public Task SaveChangesAsync(CancellationToken cancellationToken) =>
        dbContext.SaveChangesAsync(cancellationToken);
}
