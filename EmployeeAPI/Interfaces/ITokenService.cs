using StaffSync.DTOs.Auth;

namespace StaffSync.Interfaces;

public interface ITokenService
{
    LoginResponse CreateToken(
        Guid userId,
        string email,
        string accountType,
        Guid? employeeId
    );
}
