using StaffSync.DTOs.Employee;

namespace StaffSync.Interfaces;

public interface IEmployeeService
{
    Task<IReadOnlyList<EmployeeResponseDto>> GetAllAsync(
        CancellationToken cancellationToken
    );

    Task<EmployeeResponseDto> GetByIdAsync(
        Guid id,
        CancellationToken cancellationToken
    );

    Task<EmployeeResponseDto> GetMyProfileAsync(
        Guid employeeId,
        CancellationToken cancellationToken
    );

    Task<EmployeeResponseDto> CreateAsync(
        Guid hrId,
        CreateEmployeeDto request,
        CancellationToken cancellationToken
    );

    Task UpdateAsync(
        Guid id,
        UpdateEmployeeDto request,
        CancellationToken cancellationToken
    );

    Task<EmployeeResponseDto> UpdateMyProfileAsync(
        Guid employeeId,
        UpdateProfileDto request,
        CancellationToken cancellationToken
    );

    Task DeleteAsync(Guid id, CancellationToken cancellationToken);
}
