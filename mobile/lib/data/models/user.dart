enum UserRole { admin, pegawai }

UserRole roleFromString(String s) {
  switch (s) {
    case 'admin':
      return UserRole.admin;
    case 'pegawai':
      return UserRole.pegawai;
    default:
      throw ArgumentError('Unknown role: $s');
  }
}

class AuthUser {
  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.employeeId,
    this.employeeCode,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final int? employeeId;
  final String? employeeCode;

  bool get isAdmin => role == UserRole.admin;
  bool get isEmployee => role == UserRole.pegawai;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: roleFromString(json['role'] as String),
        employeeId: json['employee_id'] as int?,
        employeeCode: json['employee_code'] as String?,
      );
}
