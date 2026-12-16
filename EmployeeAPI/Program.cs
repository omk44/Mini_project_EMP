using System.IdentityModel.Tokens.Jwt;
using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi;
using Scalar.AspNetCore;
using StaffSync.Constants;
using StaffSync.Interfaces;
using StaffSync.Options;
using StaffSync.Services;
using StaffSync.Context;
using StaffSync.Models;
using StaffSync.Repositories;
using StaffSync.Middleware;

var builder = WebApplication.CreateBuilder(args);

var databasePath = Path.GetFullPath(
    builder.Configuration["EmployeeDatabasePath"]
        ?? throw new InvalidOperationException(
            "EmployeeDatabasePath must be configured."
        ),
    builder.Environment.ContentRootPath
);
Directory.CreateDirectory(
    Path.GetDirectoryName(databasePath)
        ?? throw new InvalidOperationException(
            "The database path must include a directory."
        )
);
var connectionString = new SqliteConnectionStringBuilder
{
    DataSource = databasePath,
}.ToString();

var jwtOptions = builder.Configuration
    .GetSection(JwtOptions.SectionName)
    .Get<JwtOptions>()
    ?? throw new InvalidOperationException("JWT settings are missing.");
if (Encoding.UTF8.GetByteCount(jwtOptions.SigningKey) < 32)
{
    throw new InvalidOperationException(
        "Authentication:Jwt:SigningKey must contain at least 32 UTF-8 bytes. Configure it with .NET user-secrets."
    );
}
if (
    string.IsNullOrWhiteSpace(jwtOptions.Issuer)
    || string.IsNullOrWhiteSpace(jwtOptions.Audience)
    || jwtOptions.LifetimeMinutes is < 1 or > 1440
)
{
    throw new InvalidOperationException(
        "JWT issuer, audience, and a lifetime between 1 and 1440 minutes must be configured."
    );
}

builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlite(
        connectionString,
        sqlite => sqlite.MigrationsAssembly(typeof(AppDbContext).Assembly.FullName)
    )
);
builder.Services
    .AddOptions<JwtOptions>()
    .BindConfiguration(JwtOptions.SectionName)
    .ValidateOnStart();
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.MapInboundClaims = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(jwtOptions.SigningKey)
            ),
            ValidateIssuer = true,
            ValidIssuer = jwtOptions.Issuer,
            ValidateAudience = true,
            ValidAudience = jwtOptions.Audience,
            ValidateLifetime = true,
            ClockSkew = TimeSpan.Zero,
            NameClaimType = JwtRegisteredClaimNames.Sub,
        };
    });
builder.Services.AddAuthorization(options =>
{
    options.AddPolicy(
        AuthorizationPolicies.HR,
        policy => policy.RequireClaim(AuthenticationClaims.AccountType, AccountTypes.HR)
    );
    options.AddPolicy(
        AuthorizationPolicies.Employee,
        policy =>
            policy.RequireClaim(
                AuthenticationClaims.AccountType,
                AccountTypes.Employee
            )
    );
});
builder.Services.AddScoped<IPasswordHasher<HR>, PasswordHasher<HR>>();
builder.Services.AddScoped<IPasswordHasher<Employee>, PasswordHasher<Employee>>();
builder.Services.AddScoped<IHRRepository, HRRepository>();
builder.Services.AddScoped<IEmployeeRepository, EmployeeRepository>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IHRService, HRService>();
builder.Services.AddScoped<IEmployeeService, EmployeeService>();
builder.Services.AddScoped<ITokenService, TokenService>();
builder.Services.AddScoped<DevelopmentUserSeeder>();
builder.Services.AddControllers();
builder.Services.AddHealthChecks();
builder.Services.AddOpenApi(options =>
{
    options.AddDocumentTransformer((document, _, _) =>
    {
        var components = document.Components ?? new OpenApiComponents();
        document.Components = components;
        components.SecuritySchemes ??=
            new Dictionary<string, IOpenApiSecurityScheme>();
        components.SecuritySchemes["Bearer"] = new OpenApiSecurityScheme
        {
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT",
        };

        foreach (var (path, pathItem) in document.Paths)
        {
            if (path.StartsWith("/api/auth/", StringComparison.Ordinal))
            {
                continue;
            }

            if (pathItem?.Operations is null)
            {
                continue;
            }

            foreach (var operation in pathItem.Operations.Values)
            {
                operation.Security ??= new List<OpenApiSecurityRequirement>();
                operation.Security.Add(
                    new OpenApiSecurityRequirement
                    {
                        [new OpenApiSecuritySchemeReference("Bearer", document)] =
                            new List<string>(),
                    }
                );
            }
        }

        return Task.CompletedTask;
    });
});
builder.Services.AddExceptionHandler<ExceptionMiddleware>();
builder.Services.AddProblemDetails();
builder.Services.AddCors(options =>
{
    options.AddPolicy(
        "FlutterWeb",
        policy =>
            policy
                .SetIsOriginAllowed(origin =>
                    Uri.TryCreate(origin, UriKind.Absolute, out var uri)
                    && uri.IsLoopback
                )
                .AllowAnyHeader()
                .AllowAnyMethod()
    );
});

var app = builder.Build();

app.UseExceptionHandler();
app.UseStatusCodePages();
app.UseCors("FlutterWeb");
app.UseAuthentication();
app.UseAuthorization();
app.MapHealthChecks("/api/health");
app.MapControllers();
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
    app.MapScalarApiReference(
        "/swagger",
        options => options
            .WithTitle("StaffSync API")
            .AddPreferredSecuritySchemes(new[] { "Bearer" })
            .AddHttpAuthentication("Bearer", _ => { })
    );
}

await using (var scope = app.Services.CreateAsyncScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    await dbContext.Database.MigrateAsync();

    if (app.Environment.IsDevelopment())
    {
        await scope.ServiceProvider
            .GetRequiredService<DevelopmentUserSeeder>()
            .SeedAsync(CancellationToken.None);
    }
}

app.Run(builder.Configuration["StaffSyncUrl"] ?? "http://0.0.0.0:5000");
