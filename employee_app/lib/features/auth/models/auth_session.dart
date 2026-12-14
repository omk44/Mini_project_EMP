class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresAtUtc,
    required this.user,
  });

  final String accessToken;
  final DateTime expiresAtUtc;
  final AuthUser user;

  bool get isExpired => !expiresAtUtc.isAfter(DateTime.now().toUtc());

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    if (userJson is! Map) {
      throw const FormatException(
        'Expected user details in the login response.',
      );
    }

    return AuthSession(
      accessToken: json['accessToken'] as String,
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
      user: AuthUser.fromJson(Map<String, dynamic>.from(userJson)),
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'expiresAtUtc': expiresAtUtc.toIso8601String(),
    'user': user.toJson(),
  };
}

class AuthUser {
  const AuthUser({
    required this.userId,
    required this.email,
    required this.roles,
    required this.employeeId,
  });

  static const hrRole = 'HR';
  static const employeeRole = 'Employee';

  final String userId;
  final String email;
  final List<String> roles;
  final String? employeeId;

  bool get isHr => roles.contains(hrRole);
  bool get isEmployee => roles.contains(employeeRole);

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rolesJson = json['roles'];
    if (rolesJson is! List || rolesJson.any((role) => role is! String)) {
      throw const FormatException('Expected a list of user roles.');
    }

    return AuthUser(
      userId: json['userId'] as String,
      email: json['email'] as String,
      roles: List<String>.unmodifiable(rolesJson.cast<String>()),
      employeeId: json['employeeId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'email': email,
    'roles': roles,
    'employeeId': employeeId,
  };
}
