# StaffSync | Backend walkthrough and presentation notes

Read this with the project open. Paths below start in EmployeeAPI unless marked Flutter. Use Ctrl+G in your editor to jump to a line. The ranges group statements that work together.

## 1. Start with the architecture

StaffSync is a single ASP.NET Core 10 Web API with a Flutter client. The API uses controllers, services and repositories in one project. EF Core talks to SQLite. Flutter has separate UI, business and data folders, plus local storage and pending operations for offline sync. A local change and a successful API write are two different events.

| Folder | Question it answers | Example |
|---|---|---|
| Controllers | Which HTTP request came in and what response goes out? | AuthController turns a failed login into 401 |
| DTOs | What may cross the API boundary? | LoginRequest accepts email and password. LoginResponse omits the password hash |
| Interfaces | Which operations does a class need? | IAuthService declares the login contract |
| Services | What rules apply? | AuthService rejects inactive employees |
| Repositories | How do we retrieve and save entities? | EmployeeRepository.cs 28–35 looks up an email |
| Models, Context, Migrations | What is persisted and how does the schema evolve? | AppDbContext exposes HRs and Employees and configures separate unique email indexes |
| Options, Constants | What varies by deployment and what names must code agree on? | JwtOptions supplies lifetime. AuthenticationClaims supplies claim names |
| Exceptions, Middleware | How do domain errors become HTTP responses? | ExceptionMiddleware maps missing data to 404 and conflicts to 409 |

**C# reading key.** In `public sealed class AuthController(IAuthService authService, ITokenService tokens) : ControllerBase`, public controls visibility, sealed prevents subclassing, the parentheses declare a primary constructor, and ControllerBase provides helpers like Ok and Unauthorized. ASP.NET supplies the configured service. In `Task<LoginResponse?>`, Task represents asynchronous work and ? permits a null result. await waits for completion without holding a thread during database I/O. CancellationToken carries cancellation signals and has nothing to do with the JWT. Attributes in square brackets add metadata. A lambda like `policy => policy.RequireClaim(...)` configures the object on its left.

## 2. What runs at startup?

Open [Program.cs](EmployeeAPI/Program.cs). Registration describes what the app will use. Middleware runs on incoming requests.

| Lines | Read them this way |
|---|---|
| 19–37 | Create the application builder, resolve the database path, ensure the directory exists and build a SQLite connection string. |
| 39–58 | Read Authentication:Jwt. Fail early for a key shorter than 32 UTF-8 bytes, blank issuer or audience, or a lifetime outside 1–1440 minutes. Length alone cannot guarantee randomness. |
| 60–69 | Register EF Core and bind JwtOptions. TokenService receives those settings through IOptions. The explicit checks above enforce the constraints. |
| 70–74 | Select Bearer as the default authentication scheme. Keep original claim names so the controllers can read sub directly. |
| 75–80 | Supply the symmetric key used to validate the signature. The token issuer and verifier share this secret. Flutter never needs it. |
| 81–84 | Match the issuer and audience. appsettings.json defaults to StaffSync and StaffSyncApp respectively. |
| 85–89 | Check the validity window with zero clock tolerance. Use sub as the identity name. This setting does not grant access. |
| 90–104 | Register two named policies. HR requires account_type equal to HR. Employee requires account_type equal to Employee. Neither grants the other implicitly. |
| 105–115 | Register hashers, repositories, services, seeder, controllers and health checks. Scoped means one instance per service registration per request scope in normal HTTP use. |
| 116–158 | Describe bearer authentication for OpenAPI clients. The documentation itself does not enforce permissions. |
| 159–180 | Configure errors and a CORS policy for loopback browser origins. CORS does not verify a user's identity. |
| 181–184 | Authentication establishes HttpContext.User for a valid bearer token. Authorization evaluates endpoint requirements. Map health and controller endpoints. |
| 185–210 | Development exposes API documentation. Startup applies migrations in every environment and runs the user seeder only in development. The default server binding is HTTP on port 5000 on all interfaces. |

## 3. First request — prove the password

Flutter sends `POST /api/auth/login` with JSON containing email and password. The account type comes from the database lookup. Selecting HR in the UI cannot grant HR access.

| File and lines | What happens |
|---|---|
| [LoginRequest.cs](EmployeeAPI/DTOs/Auth/LoginRequest.cs) 6–15 | The record defines required fields, email format and length limits. With ApiController, invalid input can produce 400 before Login runs. |
| [AuthController.cs](EmployeeAPI/Controllers/AuthController.cs) 8–12, 31–33 | Combine the controller route with the POST action. AllowAnonymous lets a caller log in without an existing token. |
| 34–40 | Describe possible responses and accept the bound request and cancellation signal. ProducesResponseType documents outcomes. |
| 41–54 | Await LoginAsync. A null result produces a generic 401 so the response does not say which credential failed. Success returns 200 with the response object. |
| [AuthService.cs](EmployeeAPI/Services/AuthService.cs) 9–20 | Inject two repositories, two typed ASP.NET Core Identity password hashers and a token service. This uses Identity hashing components with custom account tables. |
| 22–24, 83–84 | Trim and lowercase email, then query HR first. Password text stays unchanged. |
| 26–34 | Verify the submitted password against the stored HR hash. Failure ends the login immediately. There is no employee fallback when an HR record matched. |
| 35–41 | A successful hash marked SuccessRehashNeeded is upgraded and saved. Issue an HR token with a null employee ID. |
| 44–55 | Only if HR was absent, look for an employee. Reject missing, inactive or passwordless records. |
| 57–73 | Verify the employee password and upgrade its hash if needed. |
| 75–80 | Issue an Employee token. The same employee GUID is passed as both user ID and employee ID in this implementation. |

**Where did the hash come from?** [EmployeeService.cs](EmployeeAPI/Services/EmployeeService.cs) 58–123 checks the creator, handles repeated create requests with matching ID, creator and email, checks email availability, maps fields, hashes the supplied password at 107–110 and saves. A conflicting ID or unique email conflict can result in 409. The password hash verifies credentials. The JWT signing key protects tokens. They serve separate purposes.

## 4. Generate the JWT

Read [TokenService.cs](EmployeeAPI/Services/TokenService.cs) as one sequence.

| Lines | Meaning |
|---|---|
| 17–23 | Inject JWT settings and the database. SHA-256 hashes a random refresh secret for database lookup. Password verification still uses PasswordHasher. |
| 24–42 | On login, remove expired rows and create one RefreshSessions row for this sign-in, valid for seven days. |
| 43–77 | Look up the submitted hash, check expiry and reload the account. Reject missing or inactive accounts. Replace the hash. EF checks the original hash so simultaneous renewals cannot both succeed. |
| 78–83 | Logout deletes the row matching the current refresh token. |
| 84–93 | Generate a fresh random refresh token. Limit the access token lifetime to 30 minutes or the time left until the original deadline, whichever is shorter. |
| 94–110 | Build claims including sub, email, jti, account_type and employee_id for employees. |
| 111–131 | Sign with HS256 and return the JWT, refresh token, both expirations and user details. |

The compact form is `header.payload.signature`. The header identifies the algorithm. The payload carries claims. The signature is computed over the encoded header and payload with the server secret. Reading a payload is different from validating it. The payload is readable, so keep secrets out of it. Never project a live bearer token during a demo.

Illustrative employee payload excerpt, with IDs abbreviated and timestamps omitted:

```json
{
  "iss": "StaffSync",
  "aud": "StaffSyncApp",
  "sub": "employee-A",
  "email": "person@example.test",
  "jti": "unique-token-id",
  "account_type": "Employee",
  "employee_id": "employee-A"
}
```

## 5. Second request — verify the token and authorize the action

Follow Flutter under employee_app/lib.

1. features/auth/data/services/auth_api_service.dart posts the credentials. features/auth/business/services/auth_service.dart checks expiry and the selected account type before saving the session.
2. core/storage/token_storage.dart 17–41 uses FlutterSecureStorage. main.dart 27–31 gives ApiClient a token reader and a callback for unauthorized responses.
3. core/network/api_client.dart sends `Authorization: Bearer <accessToken>` on protected requests. A 401 with a token triggers renewal. A 403 does not take that branch.
4. Program.cs 181 invokes authentication. The framework's JWT bearer handler uses lines 70–89 to validate the token and populate User. There is no need to call AuthService.LoginAsync or recheck the password for each request.
5. Program.cs 182 applies the selected policy before the action executes. With the same valid employee token, the two GET requests below have different outcomes.

| Request | Decision |
|---|---|
| GET /api/employees | [EmployeeController.cs](EmployeeAPI/Controllers/EmployeeController.cs) 16–23 requires HR. Employee fails the policy and gets 403. GetAll never runs. |
| GET /api/employees/me | Lines 91–111 accept Employee. Lines 145–149 parse employee_id from User. EmployeeService 35–49 loads the row and checks activity. An active employee receives their own DTO. |

The policy decides **which action**. The claim identifies **which record**. The DTO limits **which fields**. For PUT /api/employees/me, lines 113–137 use UpdateProfileDto, which exposes only full name, email and mobile number. The employee cannot choose an ID, department or active status through this DTO.

| Route | Access | Controller lines |
|---|---|---|
| POST /api/auth/login | Anonymous | AuthController 31–54 |
| POST /api/auth/refresh | Current refresh token in request body | AuthController 13–20 |
| POST /api/auth/logout | Current refresh token in request body | AuthController 22–29 |
| GET /api/health | Public in current pipeline | Program 183 |
| GET, PUT /api/hr/me | HR, identified by sub | HRController 12–60 |
| GET, POST /api/employees | HR, create reads creator from sub | EmployeeController 16–23, 34–60 |
| GET, PUT, DELETE /api/employees/{id} | HR, target comes from route | EmployeeController 25–32, 62–89 |
| GET, PUT /api/employees/me | Employee, identified by employee_id | EmployeeController 91–149 |

## 6. Why the Constants folder exists

In [AccountTypes.cs](EmployeeAPI/Constants/AccountTypes.cs) and [AuthorizationPolicies.cs](EmployeeAPI/Constants/AuthorizationPolicies.cs), static classes group names without creating objects. A const string has a fixed compile-time value and works in attributes.

| Identifier | Meaning | Example use |
|---|---|---|
| AuthenticationClaims.AccountType | Claim key, account_type | TokenService 99 writes it. Program 94 reads it |
| AccountTypes.HR | Claim value, HR | AuthService 41 chooses it |
| AuthorizationPolicies.HR | Name of a registered rule, HR | Program 93 registers it. EmployeeController 16 requests it |
| AuthenticationClaims.EmployeeId | Claim key, employee_id | TokenService 105 writes it |

Imagine renaming the policy to ManageEmployees while keeping its condition `account_type == "HR"`. The token can stay the same. This explains why the two HR constants have separate meanings. The folder is optional. It helps avoid spelling errors and makes references searchable. A typo in a string may compile. A typo in a constant identifier usually fails the build.

One cleanup at EmployeeController.cs 147 would use `User.FindFirstValue(AuthenticationClaims.EmployeeId)` instead of repeating the literal. Keep the signing key outside constants and source control.

## 7. Demo and review

**Check the URL first.** ApiClient resolves relative paths against it. For Flutter on the same computer as the API, use `static const baseUrl = 'http://127.0.0.1:5000/api/';`. Keep the trailing slash and relative paths like `auth/login`. A phone or emulator needs an address that reaches the host. The API defaults to port 5000 on all interfaces. Set StaffSyncUrl to override it. You can also demonstrate the backend directly in the development Scalar UI.

| Demonstration | Expected result from code |
|---|---|
| Submit a malformed email | 400 from input validation |
| Submit valid-format credentials with an incorrect password | 401 from AuthController |
| Request the employee list without a token | 401 from the authentication challenge |
| Sign in as an active employee and request /me using the full employee route | 200 for that employee |
| Use that same token to list all employees | 403 because the HR policy fails |
| Sign in as HR and list employees | 200 |
| Use HR credentials to access /api/employees/me | 403 because the Employee policy fails |

**Assessment.** This is a reasonable small layered API. The repository layer makes database operations explicit, though wrapping simple EF Core calls adds files to navigate. The strongest design choices are the server-derived account type, password hashing, separate profile DTOs and centralized policies. Before a production rollout:

- Use HTTPS for deployed traffic, protect signing secrets and plan rotation. Review a standards-based identity provider for production token issuance. See [Microsoft's JWT bearer guidance](https://learn.microsoft.com/aspnet/core/security/authentication/configure-jwt-bearer-authentication).
- Decide whether all HR users should manage all employees. CreatedByHRId records the creator, while list, update and delete currently have no creator filter.
- Online logout removes the server refresh session. Offline logout clears the device only. A copied access JWT remains usable until expiry. Employee profile methods recheck active status.
- Add login throttling and backend integration tests for the table above. Include expired tokens, disabled accounts and two different employees reading their own records. Flutter tests exist, but no .NET test project was found.

## 8. Explain automatic renewal using an offline HR example

1. HR signs in Monday at 10 AM. Flutter saves both tokens together using SecureTokenStorage. The access token expires at 10:30 AM. The session ends the following Monday at 10 AM.
2. HR creates an employee offline. The existing Drift queue holds that operation. At noon the device reconnects. The employee existence check gets a 401 because the JWT expired.
3. ApiClient calls AuthProvider.refreshAccessToken. Concurrent failures share one Future. AuthService.renew calls the auth repository and AuthApiService posts the refresh token to /api/auth/refresh.
4. The backend replaces the hash and returns two new tokens. Flutter saves them and repeats the original request once. A 404 on the repeated employee lookup means sync can proceed with the usual employee POST.
5. A network error preserves credentials and queued work. An expired or rejected refresh token requires login. Signing back into the same account allows its queue to resume. If the server rotates a token but the response is lost, the old token cannot be reused.

**Presentation summary.** “The JWT proves who I am on API requests. The refresh token renews that proof without asking for my password again. Each renewal replaces the old token while keeping the original seven-day deadline.”
