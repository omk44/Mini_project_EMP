abstract final class ApiEndpoints {
  static const baseUrl = 'http://localhost:5000/api/';
  static const requestTimeout = Duration(seconds: 10);
  static const login = 'auth/login';
  static const refresh = 'auth/refresh';
  static const logout = 'auth/logout';
  static const hrProfile = 'hr/me';
  static const employees = 'employees';
  static const employeeProfile = 'employees/me';
}
