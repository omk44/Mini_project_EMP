using StaffSync.DTOs.HR;

namespace StaffSync.Interfaces;

public interface IHRService
{
    Task<HRResponseDto> GetProfileAsync(Guid hrId, CancellationToken cancellationToken);

    Task<HRResponseDto> UpdateProfileAsync(
        Guid hrId,
        UpdateHRDto request,
        CancellationToken cancellationToken
    );
}
