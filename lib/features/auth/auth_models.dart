class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.avatarUrl,
  });

  final String id, email, firstName, lastName, role;
  final String? avatarUrl;

  String get fullName => '$firstName $lastName'.trim();

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        id: j['id'] as String,
        email: (j['email'] as String?) ?? '',
        firstName: (j['firstName'] as String?) ?? '',
        lastName: (j['lastName'] as String?) ?? '',
        role: (j['role'] as String?) ?? 'STUDENT',
        avatarUrl: j['avatarUrl'] as String?,
      );
}
