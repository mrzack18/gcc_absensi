import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/http/api_client.dart';
import '../../core/config/env.dart';
import '../models/attendance.dart';

class AttendanceRepository {
  static const _base = '/api/me';
  static const _attendance = '$_base/attendance';

  Future<TodayBundle> today() => callApi<TodayBundle>(
        () => ApiClient.instance.dio.get('$_base/today'),
        (data) => TodayBundle.fromJson(data as Map<String, dynamic>),
      );

  Future<List<AttendanceListItem>> list({String? from, String? to}) =>
      callApi<List<AttendanceListItem>>(
        () => ApiClient.instance.dio.get(
          _attendance,
          queryParameters: {
            if (from != null) 'from': from,
            if (to != null) 'to': to,
          },
        ),
        (data) => (data as List)
            .map((e) => AttendanceListItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<AttendanceDetail> detail(int id) => callApi<AttendanceDetail>(
        () => ApiClient.instance.dio.get('$_attendance/$id'),
        (data) => AttendanceDetail.fromJson(data as Map<String, dynamic>),
      );

  /// Mengirim check-in ke backend. `photoPath` adalah path file lokal
  /// hasil tangkapan kamera (`ImageSource.camera`).
  Future<AttendanceDetail> checkIn({
    required String photoPath,
    required double lat,
    required double lng,
  }) async {
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(photoPath, filename: p.basename(photoPath)),
      'lat': lat.toString(),
      'lng': lng.toString(),
    });
    return callApi<AttendanceDetail>(
      () => ApiClient.instance.dio.post(
        '$_attendance/check-in',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      ),
      (data) => AttendanceDetail.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<AttendanceDetail> checkOut({
    required String photoPath,
    required double lat,
    required double lng,
    required List<int> checkedItemIds,
    String? workReport,
  }) async {
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(photoPath, filename: p.basename(photoPath)),
      'lat': lat.toString(),
      'lng': lng.toString(),
      'checklist_item_ids': checkedItemIds, // dio kirim sebagai multi-field
      if (workReport != null && workReport.trim().isNotEmpty)
        'work_report': workReport.trim(),
    });
    return callApi<AttendanceDetail>(
      () => ApiClient.instance.dio.post(
        '$_attendance/check-out',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      ),
      (data) => AttendanceDetail.fromJson(data as Map<String, dynamic>),
    );
  }

  /// Helper: konversi path relatif di server jadi URL foto yang bisa di-load.
  /// Mis. `attendance/2026-09-03/abc.jpg` -> `http://laptop:3000/uploads/attendance/2026-09-03/abc.jpg`
  String photoUrl(String relativePath) {
    if (relativePath.startsWith('http')) return relativePath;
    return '${AppConfig.apiBaseUrl}/uploads/$relativePath';
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(),
);
