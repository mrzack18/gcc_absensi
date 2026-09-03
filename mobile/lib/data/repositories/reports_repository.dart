import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/config/env.dart';
import '../../core/http/api_client.dart';
import '../models/attendance.dart';

class ReportItem {
  ReportItem({
    required this.id,
    required this.date,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    this.shiftName,
    this.shiftStart,
    this.shiftEnd,
    this.checkInAt,
    this.checkOutAt,
    required this.status,
    required this.overtimeMinutes,
  });
  final int id;
  final String date;
  final int employeeId;
  final String employeeName;
  final String employeeCode;
  final String? shiftName;
  final String? shiftStart;
  final String? shiftEnd;
  final String? checkInAt;
  final String? checkOutAt;
  final AttendanceStatus status;
  final int overtimeMinutes;

  factory ReportItem.fromJson(Map<String, dynamic> json) => ReportItem(
        id: json['id'] as int,
        date: json['date'] as String,
        employeeId: json['employee_id'] as int,
        employeeName: json['employee_name'] as String,
        employeeCode: json['employee_code'] as String,
        shiftName: json['shift_name'] as String?,
        shiftStart: json['shift_start'] as String?,
        shiftEnd: json['shift_end'] as String?,
        checkInAt: json['check_in_at'] as String?,
        checkOutAt: json['check_out_at'] as String?,
        status: attendanceStatusFromString(json['status'] as String),
        overtimeMinutes: json['overtime_minutes'] as int? ?? 0,
      );
}

class ReportsRepository {
  Future<AttendanceDetail> detail(int id) => callApi<AttendanceDetail>(
        () => ApiClient.instance.dio.get('/api/admin/attendances/$id'),
        (data) => AttendanceDetail.fromJson(data as Map<String, dynamic>),
      );

  Future<List<ReportItem>> list({
    String? dateFrom,
    String? dateTo,
    int? employeeId,
    int? shiftId,
    String? status,
  }) =>
      callApi<List<ReportItem>>(
        () => ApiClient.instance.dio.get(
          '/api/admin/reports',
          queryParameters: {
            if (dateFrom != null) 'date_from': dateFrom,
            if (dateTo != null) 'date_to': dateTo,
            if (employeeId != null) 'employee_id': employeeId,
            if (shiftId != null) 'shift_id': shiftId,
            if (status != null) 'status': status,
          },
        ),
        (data) => (data as List)
            .map((e) => ReportItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Export CSV. Simpan ke temp dir HP dan kembalikan path file.
  Future<File> exportCsvToFile({
    String? dateFrom,
    String? dateTo,
    int? employeeId,
    int? shiftId,
    String? status,
  }) async {
    final res = await ApiClient.instance.dio.get(
      '/api/admin/reports/export',
      queryParameters: {
        'format': 'csv',
        if (dateFrom != null) 'date_from': dateFrom,
        if (dateTo != null) 'date_to': dateTo,
        if (employeeId != null) 'employee_id': employeeId,
        if (shiftId != null) 'shift_id': shiftId,
        if (status != null) 'status': status,
      },
      options: Options(responseType: ResponseType.bytes),
    );

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final filePath = p.join(dir.path, 'laporan-absensi_$stamp.csv');
    final file = File(filePath);
    await file.writeAsBytes(res.data as List<int>);
    return file;
  }

  /// Sama dengan AttendanceRepository.photoUrl — dipakai untuk memuat foto
  /// check-in / check-out dari server.
  String photoUrl(String relativePath) {
    if (relativePath.startsWith('http')) return relativePath;
    return '${AppConfig.apiBaseUrl}/uploads/$relativePath';
  }
}

final reportsRepositoryProvider =
    Provider<ReportsRepository>((ref) => ReportsRepository());
