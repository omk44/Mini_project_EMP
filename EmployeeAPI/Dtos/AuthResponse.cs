namespace EmployeeAPI.Dtos;

/// <summary>Short-lived bearer token returned after successful authentication.</summary>
public sealed record AuthResponse(
    string AccessToken,
    DateTimeOffset ExpiresAtUtc,
    AuthenticatedUserResponse User
);
