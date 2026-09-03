import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';

class DashboardCounts {
  DashboardCounts({
    required this.totalEmployees,
    required this.hadir,
    required this.terlambat,
    required this.belumHadir,
    required this.sedangKerja,
    required this.sudahCheckout,
    required this.tidakTerjadwal,
  });
  final int totalEmployees;
  final int hadir;
  final int terlambat;
  final int belumHadir;
  final int sedangKerja;
  final int sudahCheckout;
  final int tidakTerjadwal;

  factory DashboardCounts.fromJson(Map<String, dynamic> json) => DashboardCounts(
        totalEmployees: json['total_employees'] as int? ?? 0,
        hadir: json['hadir'] as int? ?? 0,
        terlambat: json['terlambat'] as int? ?? 0,
        belumHadir: json['belum_hadir'] as int? ?? 0,
        sedangKerja: json['sedang_kerja'] as int? ?? 0,
        sudahCheckout: json['sudah_checkout'] as int? ?? 0,
        tidakTerjadwal: json['tidak_terjadwal'] as int? ?? 0,
      );
}

class DashboardRow {
  DashboardRow({
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    this.scheduleStatus,
    this.shiftId,
    this.shiftName,
    this.shiftStart,
    this.shiftEnd,
    this.attendanceId,
    this.attendanceStatus,
    this.checkInAt,
    this.checkOutAt,
    this.overtimeMinutes = 0,
  });
  final int employeeId;
  final String employeeName;
  final String employeeCode;
  final String? scheduleStatus;
  final int? shiftId;
  final String? shiftName;
  final String? shiftStart;
  final String? shiftEnd;
  final int? attendanceId;
  final String? attendanceStatus;
  final String? checkInAt;
  final String? checkOutAt;
  final int overtimeMinutes;

  bool get hasCheckedIn => checkInAt != null;
  bool get hasCheckedOut => checkOutAt != null;

  factory DashboardRow.fromJson(Map<String, dynamic> json) => DashboardRow(
        employeeId: json['employee_id'] as int,
        employeeName: json['employee_name'] as String,
        employeeCode: json['employee_code'] as String,
        scheduleStatus: json['schedule_status'] as String?,
        shiftId: json['shift_id'] as int?,
        shiftName: json['shift_name'] as String?,
        shiftStart: json['shift_start'] as String?,
        shiftEnd: json['shift_end'] as String?,
        attendanceId: json['attendance_id'] as int?,
        attendanceStatus: json['attendance_status'] as String?,
        checkInAt: json['check_in_at'] as String?,
        checkOutAt: json['check_out_at'] as String?,
        overtimeMinutes: json['overtime_minutes'] as int? ?? 0,
      );
}

class DashboardSummary {
  DashboardSummary({required this.date, required this.counts, required this.rows});
  final String date;
  final DashboardCounts counts;
  final List<DashboardRow> rows;
  factory DashboardSummary.fromJson(Map<String, dynamic> json) => DashboardSummary(
        date: json['date'] as String,
        counts: DashboardCounts.fromJson(json['counts'] as Map<String, dynamic>),
        rows: ((json['rows'] as List?) ?? const [])
            .map((e) => DashboardRow.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class DashboardRepository {
  Future<DashboardSummary> summary({String? date, int? shiftId, int? employeeId}) =>
      callApi<DashboardSummary>(
        () => ApiClient.instance.dio.get(
          '/api/admin/dashboard',
          queryParameters: {
            if (date != null) 'date': date,
            if (shiftId != null) 'shift_id': shiftId,
            if (employeeId != null) 'employee_id': employeeId,
          },
        ),
        (data) => DashboardSummary.fromJson(data as Map<String, dynamic>),
      );
}

final dashboardRepositoryProvider =
    Provider<DashboardRepository>((ref) => DashboardRepository());
