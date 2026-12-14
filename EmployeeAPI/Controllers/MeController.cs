using System.IdentityModel.Tokens.Jwt;
using EmployeeAPI.Auth;
using EmployeeAPI.Dtos;
using EmployeeAPI.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EmployeeAPI.Controllers;

[ApiController]
[Authorize(Roles = AuthRoles.Employee)]
[Route("api/me")]
public sealed class MeController : ControllerBase
{
    private readonly IEmployeeService _employeeService;

    public MeController(IEmployeeService employeeService)
    {
        _employeeService = employeeService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(EmployeeDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<EmployeeDto>> GetProfile(
        CancellationToken cancellationToken
    )
    {
        var userIdValue = User.FindFirst(JwtRegisteredClaimNames.Sub)?.Value;
        if (!Guid.TryParse(userIdValue, out var userId))
        {
            return Unauthorized();
        }

        var employee = await _employeeService.GetForUserAsync(
            userId,
            cancellationToken
        );

        return employee is null ? NotFound() : Ok(employee);
    }
}
