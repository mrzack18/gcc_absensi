enum EmployeeStatus { aktif, nonaktif }

class Employee {
  Employee({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.employeeCode,
    this.phone,
    this.position,
    required this.status,
  });

  final int id;
  final int userId;
  final String name;
  final String email;
  final String employeeCode;
  final String? phone;
  final String? position;
  final EmployeeStatus status;

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: json['id'] as int,
        userId: json['user_id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        employeeCode: json['employee_code'] as String,
        phone: json['phone'] as String?,
        position: json['position'] as String?,
        status: (json['status'] as String) == 'nonaktif'
            ? EmployeeStatus.nonaktif
            : EmployeeStatus.aktif,
      );

  @override
  bool operator ==(Object other) => identical(this, other) || (other is Employee && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
