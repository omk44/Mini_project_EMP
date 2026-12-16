using System.ComponentModel.DataAnnotations;

namespace StaffSync.DTOs.Auth;

public sealed class RefreshTokenRequest
{
    [Required, StringLength(128)]
    public required string RefreshToken { get; init; }
}
