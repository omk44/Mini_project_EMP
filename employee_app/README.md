# Employee Management Flutter app

The app uses a feature-first structure. `lib/main.dart` composes the API,
storage, repositories, and state objects; `lib/app.dart` builds the
`MaterialApp`.

## Source layout

Each feature keeps its screens and widgets in `ui/` and its observable state
in `business/providers/`. Business logic and sync coordination live in
`business/services/`. Under `data/`, use these folders as needed.

- `models/` holds the feature's data types.
- `repositories/` holds repository interfaces and their remote or offline implementations.
- `services/` holds API services such as `EmployeeApiService`.
- `storage/` holds feature-specific cache, credential and sync queue access.

## Features and shared code

- `lib/core/` contains shared theme, endpoint constants, networking, secure
  token storage, SQLite setup, validators, and reusable widgets.
- `lib/features/auth/` contains login models, API/repository code, auth state,
  and the login flow.
- `lib/features/hr/` contains HR profile data, local profile cache, state,
  dashboard, and profile screen. The dashboard preloads the profile cache and
  the profile remains viewable offline after its first successful fetch. HR
  profile edits are also saved locally and queued for synchronization.
- `lib/features/employee/` contains employee API/local storage, repositories,
  business state, CRUD screens, and employee widgets. Pending employee creation
  passwords are held in encrypted secure storage separately from the sync queue
  and removed after the API confirms creation.
- `lib/features/sync/` contains pending-operation storage, sync coordination,
  status state, and sync widgets. It retries queued HR and employee changes
  when connectivity returns.

Feature-specific data and UI stay within their feature; only genuinely shared
code belongs in `core/`.

## Run and validate

From this directory:

```powershell
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
flutter build web
```

The API base URL is configured in `lib/core/constants/api_endpoints.dart`.
