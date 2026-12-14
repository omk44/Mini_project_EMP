namespace EmployeeAPI.Dtos;

/// <summary>Identifies the account and permissions associated with a login.</summary>
public sealed record AuthenticatedUserResponse(
    Guid UserId,
    string Email,
    IReadOnlyList<string> Roles,
    Guid? EmployeeId
);
