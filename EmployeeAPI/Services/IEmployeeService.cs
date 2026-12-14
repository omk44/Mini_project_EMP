using EmployeeAPI.Dtos;

namespace EmployeeAPI.Services;

public interface IEmployeeService
{
    Task<IReadOnlyList<EmployeeDto>> GetAllAsync(CancellationToken cancellationToken);

    Task<EmployeeDto?> GetByIdAsync(Guid id, CancellationToken cancellationToken);

    Task<EmployeeDto?> GetForUserAsync(
        Guid userId,
        CancellationToken cancellationToken
    );

    Task<EmployeeMutationResult> CreateAsync(
        CreateEmployeeRequest request,
        CancellationToken cancellationToken
    );

    Task<EmployeeMutationResult> UpdateAsync(
        Guid id,
        UpdateEmployeeRequest request,
        CancellationToken cancellationToken
    );

    Task<bool> DeleteAsync(Guid id, CancellationToken cancellationToken);
}
