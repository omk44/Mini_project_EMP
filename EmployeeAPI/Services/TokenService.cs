using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using StaffSync.Constants;
using StaffSync.DTOs.Auth;
using StaffSync.Interfaces;
using StaffSync.Options;

namespace StaffSync.Services;

public sealed class TokenService(IOptions<JwtOptions> options) : ITokenService
{
    private readonly JwtOptions _options = options.Value;

    public LoginResponse CreateToken(
        Guid userId,
        string email,
        string accountType,
        Guid? employeeId
    )
    {
        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(_options.LifetimeMinutes);
        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, userId.ToString()),
            new(JwtRegisteredClaimNames.Email, email),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
            new(AuthenticationClaims.AccountType, accountType),
        };
        if (employeeId is Guid linkedEmployeeId)
        {
            claims.Add(
                new Claim(
                    AuthenticationClaims.EmployeeId,
                    linkedEmployeeId.ToString()
                )
            );
        }

        var credentials = new SigningCredentials(
            new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.SigningKey)),
            SecurityAlgorithms.HmacSha256
        );
        var token = new JwtSecurityToken(
            issuer: _options.Issuer,
            audience: _options.Audience,
            claims: claims,
            notBefore: DateTime.UtcNow,
            expires: expiresAt.UtcDateTime,
            signingCredentials: credentials
        );

        return new LoginResponse(
            new JwtSecurityTokenHandler().WriteToken(token),
            expiresAt,
            new AuthenticatedUserDto(userId, email, accountType, employeeId)
        );
    }
}
