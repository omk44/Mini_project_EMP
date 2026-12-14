using System.ComponentModel.DataAnnotations;

namespace EmployeeAPI.Dtos;

/// <summary>Credentials submitted to obtain an access token.</summary>
public sealed record LoginRequest
{
    /// <summary>Registered email address.</summary>
    [Required, EmailAddress, StringLength(254)]
    public required string Email { get; init; }

    /// <summary>Account password.</summary>
    [Required, StringLength(128, MinimumLength = 1)]
    public required string Password { get; init; }
}
