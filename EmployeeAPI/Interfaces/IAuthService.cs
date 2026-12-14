using StaffSync.DTOs.Auth;

namespace StaffSync.Interfaces;

public interface IAuthService
{
    Task<LoginResponse?> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken
    );
}
