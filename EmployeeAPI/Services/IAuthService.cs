using EmployeeAPI.Dtos;

namespace EmployeeAPI.Services;

public interface IAuthService
{
    Task<AuthResponse?> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken
    );
}
