using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using StaffSync.DTOs.HR;
using StaffSync.Interfaces;
using StaffSync.Constants;

namespace StaffSync.Controllers;

[ApiController]
[Authorize(Policy = AuthorizationPolicies.HR)]
[Route("api/hr")]
public sealed class HRController(IHRService hrService) : ControllerBase
{
    [HttpGet("me")]
    [ProducesResponseType<HRResponseDto>(StatusCodes.Status200OK)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<HRResponseDto>> GetMyProfile(
        CancellationToken cancellationToken
    )
    {
        if (!TryGetHRId(out var hrId))
        {
            return Unauthorized();
        }

        return Ok(await hrService.GetProfileAsync(hrId, cancellationToken));
    }

    [HttpPut("me")]
    [ProducesResponseType<HRResponseDto>(StatusCodes.Status200OK)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status400BadRequest)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<HRResponseDto>> UpdateMyProfile(
        UpdateHRDto request,
        CancellationToken cancellationToken
    )
    {
        if (!TryGetHRId(out var hrId))
        {
            return Unauthorized();
        }

        return Ok(
            await hrService.UpdateProfileAsync(
                hrId,
                request,
                cancellationToken
            )
        );
    }

    private bool TryGetHRId(out Guid hrId) =>
        Guid.TryParse(
            User.FindFirstValue(JwtRegisteredClaimNames.Sub),
            out hrId
        );
}
