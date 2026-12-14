namespace StaffSync.DTOs.HR;

/// <summary>Represents an HR profile returned by the API.</summary>
public sealed record HRResponseDto(
    Guid Id,
    string FullName,
    string Email,
    string MobileNumber
);
