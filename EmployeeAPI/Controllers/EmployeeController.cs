using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using StaffSync.DTOs.Employee;
using StaffSync.Interfaces;
using StaffSync.Constants;

namespace StaffSync.Controllers;

[ApiController]
[Route("api/employees")]
public sealed class EmployeeController(IEmployeeService employeeService)
    : ControllerBase
{
    [Authorize(Policy = AuthorizationPolicies.HR)]
    [HttpGet]
    [ProducesResponseType<IReadOnlyList<EmployeeResponseDto>>(
        StatusCodes.Status200OK
    )]
    public async Task<ActionResult<IReadOnlyList<EmployeeResponseDto>>> GetAll(
        CancellationToken cancellationToken
    ) => Ok(await employeeService.GetAllAsync(cancellationToken));

    [Authorize(Policy = AuthorizationPolicies.HR)]
    [HttpGet("{id:guid}")]
    [ProducesResponseType<EmployeeResponseDto>(StatusCodes.Status200OK)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<EmployeeResponseDto>> GetById(
        Guid id,
        CancellationToken cancellationToken
    ) => Ok(await employeeService.GetByIdAsync(id, cancellationToken));

    [Authorize(Policy = AuthorizationPolicies.HR)]
    [HttpPost]
    [ProducesResponseType<EmployeeResponseDto>(StatusCodes.Status201Created)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status400BadRequest)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<EmployeeResponseDto>> Create(
        CreateEmployeeDto request,
        CancellationToken cancellationToken
    )
    {
        if (!TryGetHRId(out var hrId))
        {
            return Unauthorized();
        }

        var employee = await employeeService.CreateAsync(
            hrId,
            request,
            cancellationToken
        );
        return CreatedAtAction(
            nameof(GetById),
            new { id = employee.Id },
            employee
        );
    }

    [Authorize(Policy = AuthorizationPolicies.HR)]
    [HttpPut("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status400BadRequest)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Update(
        Guid id,
        UpdateEmployeeDto request,
        CancellationToken cancellationToken
    )
    {
        await employeeService.UpdateAsync(id, request, cancellationToken);
        return NoContent();
    }

    [Authorize(Policy = AuthorizationPolicies.HR)]
    [HttpDelete("{id:guid}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Delete(
        Guid id,
        CancellationToken cancellationToken
    )
    {
        await employeeService.DeleteAsync(id, cancellationToken);
        return NoContent();
    }

    [Authorize(Policy = AuthorizationPolicies.Employee)]
    [HttpGet("me")]
    [ProducesResponseType<EmployeeResponseDto>(StatusCodes.Status200OK)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<EmployeeResponseDto>> GetMyProfile(
        CancellationToken cancellationToken
    )
    {
        if (!TryGetEmployeeId(out var employeeId))
        {
            return Unauthorized();
        }

        return Ok(
            await employeeService.GetMyProfileAsync(
                employeeId,
                cancellationToken
            )
        );
    }

    [Authorize(Policy = AuthorizationPolicies.Employee)]
    [HttpPut("me")]
    [ProducesResponseType<EmployeeResponseDto>(StatusCodes.Status200OK)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status400BadRequest)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<EmployeeResponseDto>> UpdateMyProfile(
        UpdateProfileDto request,
        CancellationToken cancellationToken
    )
    {
        if (!TryGetEmployeeId(out var employeeId))
        {
            return Unauthorized();
        }

        return Ok(
            await employeeService.UpdateMyProfileAsync(
                employeeId,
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

    private bool TryGetEmployeeId(out Guid employeeId) =>
        Guid.TryParse(
            User.FindFirstValue("employee_id"),
            out employeeId
        );
}
