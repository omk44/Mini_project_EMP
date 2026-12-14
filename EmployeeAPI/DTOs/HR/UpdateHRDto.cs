using System.ComponentModel.DataAnnotations;

namespace StaffSync.DTOs.HR;

/// <summary>Editable fields for the authenticated HR profile.</summary>
public sealed record UpdateHRDto
{
    /// <summary>HR full name.</summary>
    [Required, StringLength(120)]
    public required string FullName { get; init; }

    /// <summary>HR email address.</summary>
    [Required, EmailAddress, StringLength(254)]
    public required string Email { get; init; }

    /// <summary>HR mobile number.</summary>
    [Required, StringLength(30)]
    public required string MobileNumber { get; init; }
}
