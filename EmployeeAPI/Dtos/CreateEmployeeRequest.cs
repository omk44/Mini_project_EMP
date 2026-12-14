namespace EmployeeAPI.Dtos;

public sealed class CreateEmployeeRequest : EmployeeFieldsRequest
{
    public Guid? Id { get; init; }
}
