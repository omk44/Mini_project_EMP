using System.ComponentModel.DataAnnotations;

namespace EmployeeAPI.Dtos;

public abstract class EmployeeFieldsRequest
{
    [Required]
    [StringLength(120)]
    public string FullName { get; init; } = string.Empty;

    [Required]
    [EmailAddress]
    [StringLength(254)]
    public string Email { get; init; } = string.Empty;

    [Required]
    [StringLength(30)]
    public string MobileNumber { get; init; } = string.Empty;

    [Required]
    [StringLength(100)]
    public string Department { get; init; } = string.Empty;

    [Required]
    [StringLength(100)]
    public string Designation { get; init; } = string.Empty;

    [Required]
    public DateOnly? JoiningDate { get; init; }

    public bool IsActive { get; init; } = true;
}
