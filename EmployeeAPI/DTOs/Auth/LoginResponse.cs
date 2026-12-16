namespace StaffSync.DTOs.Auth;

/// <summary>Short-lived access token returned after successful authentication.</summary>
public sealed record LoginResponse(
    string AccessToken,
    DateTimeOffset ExpiresAtUtc,
    string RefreshToken,
    DateTimeOffset RefreshTokenExpiresAtUtc,
    AuthenticatedUserDto User
);

/// <summary>Identifies the separate HR or employee account authenticated by login.</summary>
public sealed record AuthenticatedUserDto(
    Guid UserId,
    string Email,
    string AccountType,
    Guid? EmployeeId
);
