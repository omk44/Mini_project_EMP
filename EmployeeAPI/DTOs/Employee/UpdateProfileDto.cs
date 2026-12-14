using System.ComponentModel.DataAnnotations;

namespace StaffSync.DTOs.Employee;

/// <summary>Employee-editable profile fields; HR-only fields and IDs are excluded.</summary>
public sealed record UpdateProfileDto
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
}
