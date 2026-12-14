using System.ComponentModel.DataAnnotations;

namespace StaffSync.DTOs.Employee;

/// <summary>All employee fields HR may edit; IDs and creator are server-controlled.</summary>
public sealed record UpdateEmployeeDto
{
    /// <summary>Employee full name.</summary>
    [Required, StringLength(120)]
    public required string FullName { get; init; }

    /// <summary>Employee email address.</summary>
    [Required, EmailAddress, StringLength(254)]
    public required string Email { get; init; }

    /// <summary>Employee mobile number.</summary>
    [Required, StringLength(30)]
    public required string MobileNumber { get; init; }

    /// <summary>Employee department.</summary>
    [Required, StringLength(100)]
    public required string Department { get; init; }

    /// <summary>Employee designation.</summary>
    [Required, StringLength(100)]
    public required string Designation { get; init; }

    /// <summary>Employee joining date, formatted as YYYY-MM-DD.</summary>
    [Required]
    public required DateOnly JoiningDate { get; init; }

    /// <summary>Whether the employee account is active.</summary>
    public bool IsActive { get; init; }
}
