# Employee Management

A local learning project with a Flutter web client and an ASP.NET Core API.
Employee records are stored in SQLite on the development computer; the project
does not use cloud storage or require deployment.

## Run locally

Start the API from the repository root:

```powershell
dotnet run --project .\EmployeeAPI\EmployeeAPI.csproj
```

The API listens at `http://localhost:5000`. It applies pending EF Core
migrations at startup and creates `EmployeeAPI\App_Data\employees.db`.
That database file is local and ignored by Git.

### Configure local authentication secrets (once per development machine)

The API requires a local JWT signing key and demo passwords. Keep these out of
source control; .NET User Secrets stores them outside the repository.

```powershell
dotnet user-secrets set "Authentication:Jwt:SigningKey" `
  ([Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))) `
  --project .\EmployeeAPI\EmployeeAPI.csproj

dotnet user-secrets set "Authentication:DevelopmentUsers:Hr:Password" `
  (Read-Host "Choose a local HR demo password (12+ characters, upper/lower/digit/symbol)") `
  --project .\EmployeeAPI\EmployeeAPI.csproj

dotnet user-secrets set "Authentication:DevelopmentUsers:Employee:Password" `
  (Read-Host "Choose a local employee demo password (12+ characters, upper/lower/digit/symbol)") `
  --project .\EmployeeAPI\EmployeeAPI.csproj
```

Demo account emails are `hr@example.test` (HR) and `amit@example.test`
(Employee). The passwords are the values you set above. If you need to retrieve
one, request it individually instead of printing the JWT signing key:

```powershell
dotnet user-secrets get "Authentication:DevelopmentUsers:Hr:Password" `
  --project .\EmployeeAPI\EmployeeAPI.csproj
dotnet user-secrets get "Authentication:DevelopmentUsers:Employee:Password" `
  --project .\EmployeeAPI\EmployeeAPI.csproj
```

In another terminal, start Flutter Web:

```powershell
Set-Location .\employee_app
flutter pub get
flutter run -d chrome
```

## API endpoints

- `GET /api/health` checks that the API is responding.
- `GET /api/employees` lists employees.
- `GET /api/employees/{id}` returns one employee.
- `POST /api/employees` creates an employee.
- `PUT /api/employees/{id}` updates an employee.
- `DELETE /api/employees/{id}` deletes an employee.
- `POST /api/auth/login` issues a short-lived JWT for a local account.
- `GET /api/me` returns the authenticated employee's linked profile.

Employee CRUD endpoints require an HR bearer token. Employees can only access
their own profile through `/api/me`. User accounts and roles are created only
when the API runs in Development; there is no public registration endpoint.
The API binds to loopback HTTP for local learning only and is not configured
for production use.

The employee ID is a UUID so a future offline-created employee can keep the
same ID when synchronized. Email addresses are unique, and joining dates use
the date-only `YYYY-MM-DD` format.

## Validate

```powershell
dotnet build .\EmployeeAPI\EmployeeAPI.csproj
Set-Location .\employee_app
flutter analyze
flutter test
```

The Flutter web app now signs in through the API. Use the HR account to manage
employees or the employee account to view only its linked profile. The app
stores the short-lived bearer token securely, restores a valid session on
launch, and returns to login when a protected API request receives `401`.
The API enforces role permissions independently of the UI.

Offline employee storage and synchronization remain planned for a later stage
and are not implemented yet. In Development, the API publishes its
OpenAPI document at `http://localhost:5000/openapi/v1.json` and an interactive
API testing page at `http://localhost:5000/swagger`. On that page, use
`POST /api/auth/login` with the matching demo email/password and click **Test
Request**. Copy `accessToken` from the response. In the Authentication panel,
select **Bearer** and paste the token. With the HR token, test `GET
/api/employees`, then use `POST`, `PUT`, and `DELETE` to verify CRUD. Log in
with the employee account and replace the token: `GET /api/me` returns Amit's
profile, while `GET /api/employees` returns `403 Forbidden`.
