using Microsoft.AspNetCore.Identity;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using StaffSync.DTOs.Employee;
using StaffSync.Exceptions;
using StaffSync.Interfaces;
using StaffSync.Models;

namespace StaffSync.Services;

public sealed class EmployeeService(
    IEmployeeRepository employeeRepository,
    IHRRepository hrRepository,
    IPasswordHasher<Employee> passwordHasher
) : IEmployeeService
{
    public async Task<IReadOnlyList<EmployeeResponseDto>> GetAllAsync(
        CancellationToken cancellationToken
    )
    {
        var employees = await employeeRepository.GetAllAsync(cancellationToken);
        return employees.Select(ToResponse).ToArray();
    }

    public async Task<EmployeeResponseDto> GetByIdAsync(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        var employee = await employeeRepository.GetByIdAsync(id, cancellationToken)
            ?? throw new NotFoundException("Employee was not found.");
        return ToResponse(employee);
    }

    public async Task<EmployeeResponseDto> GetMyProfileAsync(
        Guid employeeId,
        CancellationToken cancellationToken
    )
    {
        var employee = await employeeRepository.GetByIdAsync(
            employeeId,
            cancellationToken
        );
        if (employee is null || !employee.IsActive)
        {
            throw new NotFoundException("Employee profile was not found.");
        }

        return ToResponse(employee);
    }

    public async Task<EmployeeResponseDto> CreateAsync(
        Guid hrId,
        CreateEmployeeDto request,
        CancellationToken cancellationToken
    )
    {
        if (await hrRepository.GetByIdAsync(hrId, cancellationToken) is null)
        {
            throw new NotFoundException("HR account was not found.");
        }

        var email = NormalizeEmail(request.Email);
        var employeeId = request.Id ?? Guid.NewGuid();
        if (request.Id == Guid.Empty)
        {
            throw new ArgumentException("Employee ID cannot be empty.");
        }

        var existingEmployee = await employeeRepository.GetByIdAsync(
            employeeId,
            cancellationToken
        );
        if (existingEmployee is not null)
        {
            if (
                existingEmployee.CreatedByHRId == hrId
                && string.Equals(
                    existingEmployee.Email,
                    email,
                    StringComparison.OrdinalIgnoreCase
                )
            )
            {
                return ToResponse(existingEmployee);
            }

            throw new ConflictException(
                "The requested employee ID is already in use."
            );
        }

        await EnsureEmailAvailableAsync(email, excludedEmployeeId: null, cancellationToken);

        var employee = new Employee
        {
            Id = employeeId,
            CreatedByHRId = hrId,
            FullName = request.FullName.Trim(),
            Email = email,
            MobileNumber = request.MobileNumber.Trim(),
            Department = request.Department.Trim(),
            Designation = request.Designation.Trim(),
            JoiningDate = request.JoiningDate,
            IsActive = request.IsActive,
        };
        employee.PasswordHash = passwordHasher.HashPassword(
            employee,
            request.Password
        );

        await employeeRepository.AddAsync(employee, cancellationToken);
        try
        {
            await employeeRepository.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsUniqueConstraintViolation(exception))
        {
            throw new ConflictException("An account already uses this email address.");
        }

        return ToResponse(employee);
    }

    public async Task UpdateAsync(
        Guid id,
        UpdateEmployeeDto request,
        CancellationToken cancellationToken
    )
    {
        var employee = await employeeRepository.GetByIdAsync(id, cancellationToken)
            ?? throw new NotFoundException("Employee was not found.");
        var email = NormalizeEmail(request.Email);
        await EnsureEmailAvailableAsync(email, id, cancellationToken);

        employee.FullName = request.FullName.Trim();
        employee.Email = email;
        employee.MobileNumber = request.MobileNumber.Trim();
        employee.Department = request.Department.Trim();
        employee.Designation = request.Designation.Trim();
        employee.JoiningDate = request.JoiningDate;
        employee.IsActive = request.IsActive;

        try
        {
            await employeeRepository.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsUniqueConstraintViolation(exception))
        {
            throw new ConflictException("An account already uses this email address.");
        }
    }

    public async Task<EmployeeResponseDto> UpdateMyProfileAsync(
        Guid employeeId,
        UpdateProfileDto request,
        CancellationToken cancellationToken
    )
    {
        var employee = await employeeRepository.GetByIdAsync(
            employeeId,
            cancellationToken
        );
        if (employee is null || !employee.IsActive)
        {
            throw new NotFoundException("Employee profile was not found.");
        }

        var email = NormalizeEmail(request.Email);
        await EnsureEmailAvailableAsync(email, employeeId, cancellationToken);

        employee.FullName = request.FullName.Trim();
        employee.Email = email;
        employee.MobileNumber = request.MobileNumber.Trim();
        await employeeRepository.SaveChangesAsync(cancellationToken);
        return ToResponse(employee);
    }

    public async Task DeleteAsync(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        if (!await employeeRepository.DeleteAsync(id, cancellationToken))
        {
            throw new NotFoundException("Employee was not found.");
        }
    }

    private async Task EnsureEmailAvailableAsync(
        string email,
        Guid? excludedEmployeeId,
        CancellationToken cancellationToken
    )
    {
        if (
            await employeeRepository.EmailExistsAsync(
                email,
                excludedEmployeeId,
                cancellationToken
            )
            || await hrRepository.EmailExistsAsync(email, null, cancellationToken)
        )
        {
            throw new ConflictException("An account already uses this email address.");
        }
    }

    private static string NormalizeEmail(string email) =>
        email.Trim().ToLowerInvariant();

    private static bool IsUniqueConstraintViolation(DbUpdateException exception) =>
        exception.InnerException is SqliteException
        {
            SqliteExtendedErrorCode: 2067,
        };

    private static EmployeeResponseDto ToResponse(Employee employee) =>
        new(
            employee.Id,
            employee.CreatedByHRId,
            employee.FullName,
            employee.Email,
            employee.MobileNumber,
            employee.Department,
            employee.Designation,
            employee.JoiningDate,
            employee.IsActive
        );
}
