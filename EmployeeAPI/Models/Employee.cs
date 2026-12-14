namespace StaffSync.Models;

public sealed class Employee
{
    public Guid Id { get; set; }

    public Guid? CreatedByHRId { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public string MobileNumber { get; set; } = string.Empty;

    public string Department { get; set; } = string.Empty;

    public string Designation { get; set; } = string.Empty;

    public DateOnly JoiningDate { get; set; }

    public bool IsActive { get; set; }

    public string? PasswordHash { get; set; }
}
