class Schedule {
  Schedule({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.status,
    this.shiftId,
    required this.employeeName,
    required this.employeeCode,
    this.shiftName,
    this.shiftStart,
    this.shiftEnd,
  });

  final int id;
  final int employeeId;
  final String date; // YYYY-MM-DD
  final String status; // terjadwal|libur|cuti|tidak_masuk
  final int? shiftId;
  final String employeeName;
  final String employeeCode;
  final String? shiftName;
  final String? shiftStart;
  final String? shiftEnd;

  factory Schedule.fromJson(Map<String, dynamic> json) => Schedule(
        id: json['id'] as int,
        employeeId: json['employee_id'] as int,
        date: json['date'] as String,
        status: json['status'] as String,
        shiftId: json['shift_id'] as int?,
        employeeName: json['employee_name'] as String,
        employeeCode: json['employee_code'] as String,
        shiftName: json['shift_name'] as String?,
        shiftStart: json['shift_start'] as String?,
        shiftEnd: json['shift_end'] as String?,
      );
}
