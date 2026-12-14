using EmployeeAPI.Dtos;

namespace EmployeeAPI.Services;

public enum EmployeeMutationStatus
{
    Success,
    NotFound,
    Conflict,
}

public sealed record EmployeeMutationResult(
    EmployeeMutationStatus Status,
    EmployeeDto? Employee = null
);
