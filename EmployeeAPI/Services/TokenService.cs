using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using Microsoft.EntityFrameworkCore;
using StaffSync.Context;
using StaffSync.Models;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using StaffSync.Constants;
using StaffSync.DTOs.Auth;
using StaffSync.Interfaces;
using StaffSync.Options;

namespace StaffSync.Services;

public sealed class TokenService(IOptions<JwtOptions> options, AppDbContext db) : ITokenService
{
    private readonly JwtOptions _options = options.Value;

    private static string Hash(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));

    public async Task<LoginResponse> CreateTokenAsync(
        Guid userId, string email, string accountType, CancellationToken cancellationToken)
    {
        var now = DateTime.UtcNow;
        await db.RefreshSessions.Where(s => s.ExpiresUtc <= now)
            .ExecuteDeleteAsync(cancellationToken);
        var session = new RefreshSession
        {
            UserId = userId,
            AccountType = accountType,
            TokenHash = string.Empty,
            ExpiresUtc = now.AddDays(7),
        };
        var response = IssuePair(session, email);
        db.RefreshSessions.Add(session);
        await db.SaveChangesAsync(cancellationToken);
        return response;
    }
//renewalof refresh token
    public async Task<LoginResponse?> RefreshAsync(string refreshToken, CancellationToken cancellationToken)
    {
        var hash = Hash(refreshToken);
        var session = await db.RefreshSessions.SingleOrDefaultAsync(
            s => s.TokenHash == hash, cancellationToken);
        if (session is null || session.ExpiresUtc <= DateTime.UtcNow)
            return null;

        var email = session.AccountType switch
        {
            AccountTypes.HR => await db.HRs.Where(h => h.Id == session.UserId)
                .Select(h => h.Email).SingleOrDefaultAsync(cancellationToken),
            AccountTypes.Employee => await db.Employees.Where(e => e.Id == session.UserId && e.IsActive)
                .Select(e => e.Email).SingleOrDefaultAsync(cancellationToken),
            _ => null,
        };
        if (email is null)
        {
            await RevokeAsync(refreshToken, cancellationToken);
            return null;
        }

        var response = IssuePair(session, email);
        try
        {
            // EF includes the previous hash in the UPDATE condition.
            await db.SaveChangesAsync(cancellationToken);
            return response;
        }
        catch (DbUpdateConcurrencyException)
        {
            return null; // Another request already rotated or revoked this token.
        }
    }

//revocationof token
    public async Task RevokeAsync(string refreshToken, CancellationToken cancellationToken)
    {
        var hash = Hash(refreshToken);
        await db.RefreshSessions.Where(s => s.TokenHash == hash).ExecuteDeleteAsync(cancellationToken);
    }

    private LoginResponse IssuePair(RefreshSession session, string email)
    {
        var userId = session.UserId;
        var accountType = session.AccountType;
        Guid? employeeId = accountType == AccountTypes.Employee ? userId : null;
        var deadline = new DateTimeOffset(DateTime.SpecifyKind(session.ExpiresUtc, DateTimeKind.Utc));
        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(_options.LifetimeMinutes);
        if (expiresAt > deadline) expiresAt = deadline;
        var refreshToken = Convert.ToBase64String(RandomNumberGenerator.GetBytes(48));
        //rotation in token
        session.TokenHash = Hash(refreshToken);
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
            refreshToken,
            deadline,
            new AuthenticatedUserDto(userId, email, accountType, employeeId)
        );
    }
}
