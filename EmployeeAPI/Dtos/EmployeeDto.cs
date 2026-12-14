namespace EmployeeAPI.Dtos;

public sealed record EmployeeDto(
    Guid Id,
    string FullName,
    string Email,
    string MobileNumber,
    string Department,
    string Designation,
    DateOnly JoiningDate,
    bool IsActive
);
