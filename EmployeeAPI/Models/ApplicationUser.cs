using Microsoft.AspNetCore.Identity;

namespace EmployeeAPI.Models;

public sealed class ApplicationUser : IdentityUser<Guid>
{
    public Guid? EmployeeId { get; set; }
}
