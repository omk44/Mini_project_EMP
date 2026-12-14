
var builder = WebApplication.CreateBuilder(args);

// Configure CORS for Flutter Web
builder.Services.AddCors(options =>
{
    options.AddPolicy("FlutterWeb", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});

var app = builder.Build();

app.UseCors("FlutterWeb");

// In-memory employee data
var employees = new List<Employee>
{
    new Employee(1, "Rahul"),
    new Employee(2, "Amit"),
    new Employee(3, "Jay")
};

// GET: Check whether API is running
app.MapGet("/", () => "Employee API is running");

// GET: Fetch all employees
app.MapGet("/api/employees", () =>
{
    return Results.Ok(employees);
});

// GET: Fetch employee by ID
app.MapGet("/api/employees/{id}", (int id) =>
{
    var employee = employees.Find(e => e.Id == id);

    if (employee == null)
        return Results.NotFound("Employee not found");

    return Results.Ok(employee);
});

// POST: Create employee
app.MapPost("/api/employees", (Employee employee) =>
{
    if (string.IsNullOrWhiteSpace(employee.Name))
        return Results.BadRequest("Name is required");

    if (employees.Any(e => e.Id == employee.Id))
        return Results.Conflict("Employee ID already exists");

    employees.Add(employee);

    return Results.Created(
        $"/api/employees/{employee.Id}",
        employee
    );
});

// PUT: Update employee
app.MapPut("/api/employees/{id}", (int id, Employee employee) =>
{
    int index = employees.FindIndex(e => e.Id == id);

    if (index == -1)
        return Results.NotFound("Employee not found");

    if (string.IsNullOrWhiteSpace(employee.Name))
        return Results.BadRequest("Name is required");

    employees[index] = new Employee(id, employee.Name);

    return Results.NoContent();
});

// DELETE: Delete employee
app.MapDelete("/api/employees/{id}", (int id) =>
{
    var employee = employees.Find(e => e.Id == id);

    if (employee == null)
        return Results.NotFound("Employee not found");

    employees.Remove(employee);

    return Results.NoContent();
});

// Start API on port 5000
app.Run("http://localhost:5000");

// Employee model
record Employee(int Id, string Name);
