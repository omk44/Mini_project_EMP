using System.ComponentModel.DataAnnotations;

namespace StaffSync.DTOs.Employee;

/// <summary>Profile and initial credential used by HR to create an employee account.</summary>
public sealed record CreateEmployeeDto
{
    /// <summary>
    /// Optional client-generated identifier for retry-safe offline synchronization.
    /// </summary>
    public Guid? Id { get; init; }

    /// <summary>Employee full name.</summary>
    [Required, StringLength(120)]
    public required string FullName { get; init; }

    /// <summary>Employee email address, also used to sign in.</summary>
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
    public bool IsActive { get; init; } = true;

    /// <summary>Initial password; stored only as a salted password hash.</summary>
    [Required, StringLength(128, MinimumLength = 12)]
    public required string Password { get; init; }
}
