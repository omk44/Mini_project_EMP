namespace StaffSync.DTOs.Employee;

/// <summary>Represents an employee profile returned by the API.</summary>
public sealed record EmployeeResponseDto(
    Guid Id,
    Guid? CreatedByHRId,
    string FullName,
    string Email,
    string MobileNumber,
    string Department,
    string Designation,
    DateOnly JoiningDate,
    bool IsActive
);
