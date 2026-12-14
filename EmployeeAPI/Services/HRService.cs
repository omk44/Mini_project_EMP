using StaffSync.DTOs.HR;
using StaffSync.Exceptions;
using StaffSync.Interfaces;
using StaffSync.Models;

namespace StaffSync.Services;

public sealed class HRService(
    IHRRepository hrRepository,
    IEmployeeRepository employeeRepository
) : IHRService
{
    public async Task<HRResponseDto> GetProfileAsync(
        Guid hrId,
        CancellationToken cancellationToken
    )
    {
        var hr = await hrRepository.GetByIdAsync(hrId, cancellationToken)
            ?? throw new NotFoundException("HR profile was not found.");
        return ToResponse(hr);
    }

    public async Task<HRResponseDto> UpdateProfileAsync(
        Guid hrId,
        UpdateHRDto request,
        CancellationToken cancellationToken
    )
    {
        var hr = await hrRepository.GetByIdAsync(hrId, cancellationToken)
            ?? throw new NotFoundException("HR profile was not found.");
        var email = NormalizeEmail(request.Email);
        if (
            await hrRepository.EmailExistsAsync(email, hrId, cancellationToken)
            || await employeeRepository.EmailExistsAsync(email, null, cancellationToken)
        )
        {
            throw new ConflictException("An account already uses this email address.");
        }

        hr.FullName = request.FullName.Trim();
        hr.Email = email;
        hr.MobileNumber = request.MobileNumber.Trim();
        await hrRepository.SaveChangesAsync(cancellationToken);
        return ToResponse(hr);
    }

    private static string NormalizeEmail(string email) =>
        email.Trim().ToLowerInvariant();

    private static HRResponseDto ToResponse(HR hr) =>
        new(hr.Id, hr.FullName, hr.Email, hr.MobileNumber);
}
