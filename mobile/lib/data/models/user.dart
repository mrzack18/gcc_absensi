enum UserRole { admin, pegawai, owner }

UserRole roleFromString(String s) {
  switch (s) {
    case 'admin':
      return UserRole.admin;
    case 'pegawai':
      return UserRole.pegawai;
    case 'owner':
      return UserRole.owner;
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
    this.phone,
    this.employeeId,
    this.employeeCode,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final int? employeeId;
  final String? employeeCode;

  bool get isAdmin => role == UserRole.admin || role == UserRole.owner;
  bool get isOwner => role == UserRole.owner;
  bool get isEmployee => role == UserRole.pegawai;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: roleFromString(json['role'] as String),
        phone: json['phone'] as String?,
        employeeId: json['employee_id'] as int?,
        employeeCode: json['employee_code'] as String?,
      );
}
