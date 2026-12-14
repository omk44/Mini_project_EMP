using EmployeeAPI.Data;
using EmployeeAPI.Dtos;
using EmployeeAPI.Models;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;

namespace EmployeeAPI.Services;

public sealed class EmployeeService : IEmployeeService
{
    private readonly EmployeeDbContext _dbContext;

    public EmployeeService(EmployeeDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<EmployeeDto>> GetAllAsync(
        CancellationToken cancellationToken
    )
    {
        var employees = await _dbContext
            .Employees.AsNoTracking()
            .OrderBy(employee => employee.FullName)
            .ToListAsync(cancellationToken);

        return employees.Select(ToDto).ToArray();
    }

    public async Task<EmployeeDto?> GetByIdAsync(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        var employee = await _dbContext.Employees
            .AsNoTracking()
            .FirstOrDefaultAsync(item => item.Id == id, cancellationToken);

        return employee is null ? null : ToDto(employee);
    }

    public async Task<EmployeeDto?> GetForUserAsync(
        Guid userId,
        CancellationToken cancellationToken
    )
    {
        var employeeId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.Id == userId)
            .Select(user => user.EmployeeId)
            .FirstOrDefaultAsync(cancellationToken);

        return employeeId is Guid id
            ? await GetByIdAsync(id, cancellationToken)
            : null;
    }

    public async Task<EmployeeMutationResult> CreateAsync(
        CreateEmployeeRequest request,
        CancellationToken cancellationToken
    )
    {
        var email = NormalizeEmail(request.Email);
        var id = request.Id.GetValueOrDefault();
        if (id == Guid.Empty)
        {
            id = Guid.NewGuid();
        }

        var alreadyExists = await _dbContext.Employees.AnyAsync(
            employee => employee.Id == id || employee.Email == email,
            cancellationToken
        );
        if (alreadyExists)
        {
            return new EmployeeMutationResult(EmployeeMutationStatus.Conflict);
        }

        var employee = new Employee { Id = id };
        ApplyFields(employee, request, email);

        _dbContext.Employees.Add(employee);

        try
        {
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsSqliteConstraintViolation(exception))
        {
            _dbContext.Entry(employee).State = EntityState.Detached;
            return new EmployeeMutationResult(EmployeeMutationStatus.Conflict);
        }

        return new EmployeeMutationResult(
            EmployeeMutationStatus.Success,
            ToDto(employee)
        );
    }

    public async Task<EmployeeMutationResult> UpdateAsync(
        Guid id,
        UpdateEmployeeRequest request,
        CancellationToken cancellationToken
    )
    {
        var employee = await _dbContext.Employees.FirstOrDefaultAsync(
            item => item.Id == id,
            cancellationToken
        );
        if (employee is null)
        {
            return new EmployeeMutationResult(EmployeeMutationStatus.NotFound);
        }

        var email = NormalizeEmail(request.Email);
        var emailAlreadyUsed = await _dbContext.Employees.AnyAsync(
            item => item.Id != id && item.Email == email,
            cancellationToken
        );
        if (emailAlreadyUsed)
        {
            return new EmployeeMutationResult(EmployeeMutationStatus.Conflict);
        }

        ApplyFields(employee, request, email);

        try
        {
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsSqliteConstraintViolation(exception))
        {
            return new EmployeeMutationResult(EmployeeMutationStatus.Conflict);
        }

        return new EmployeeMutationResult(
            EmployeeMutationStatus.Success,
            ToDto(employee)
        );
    }

    public async Task<bool> DeleteAsync(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        var employee = await _dbContext.Employees.FirstOrDefaultAsync(
            item => item.Id == id,
            cancellationToken
        );
        if (employee is null)
        {
            return false;
        }

        _dbContext.Employees.Remove(employee);
        await _dbContext.SaveChangesAsync(cancellationToken);
        return true;
    }

    private static string NormalizeEmail(string email) =>
        email.Trim().ToLowerInvariant();

    private static void ApplyFields(
        Employee employee,
        EmployeeFieldsRequest request,
        string normalizedEmail
    )
    {
        employee.FullName = request.FullName.Trim();
        employee.Email = normalizedEmail;
        employee.MobileNumber = request.MobileNumber.Trim();
        employee.Department = request.Department.Trim();
        employee.Designation = request.Designation.Trim();
        employee.JoiningDate = request.JoiningDate
            ?? throw new ArgumentException("JoiningDate is required.", nameof(request));
        employee.IsActive = request.IsActive;
    }

    private static bool IsSqliteConstraintViolation(DbUpdateException exception) =>
        exception.InnerException is SqliteException { SqliteErrorCode: 19 };

    private static EmployeeDto ToDto(Employee employee) =>
        new(
            employee.Id,
            employee.FullName,
            employee.Email,
            employee.MobileNumber,
            employee.Department,
            employee.Designation,
            employee.JoiningDate,
            employee.IsActive
        );
}
