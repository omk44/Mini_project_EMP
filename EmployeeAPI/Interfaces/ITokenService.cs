using StaffSync.DTOs.Auth;

namespace StaffSync.Interfaces;

public interface ITokenService
{
    Task<LoginResponse> CreateTokenAsync(
        Guid userId,
        string email,
        string accountType,
        CancellationToken cancellationToken
    );
    Task<LoginResponse?> RefreshAsync(string refreshToken, CancellationToken cancellationToken);
    Task RevokeAsync(string refreshToken, CancellationToken cancellationToken);
}
