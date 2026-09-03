import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/schedule.dart';

class BulkScheduleResult {
  BulkScheduleResult({required this.inserted, required this.updated, required this.dates, required this.employees});
  final int inserted;
  final int updated;
  final int dates;
  final int employees;

  factory BulkScheduleResult.fromJson(Map<String, dynamic> json) => BulkScheduleResult(
        inserted: json['inserted'] as int,
        updated: json['updated'] as int,
        dates: json['dates'] as int,
        employees: json['employees'] as int,
      );
}

class ScheduleRepository {
  static const _path = '/api/admin/schedules';

  Future<List<Schedule>> list({
    String? dateFrom,
    String? dateTo,
    int? employeeId,
    int? shiftId,
    String? status,
  }) =>
      callApi<List<Schedule>>(
        () => ApiClient.instance.dio.get(
          _path,
          queryParameters: {
            if (dateFrom != null) 'date_from': dateFrom,
            if (dateTo != null) 'date_to': dateTo,
            if (employeeId != null) 'employee_id': employeeId,
            if (shiftId != null) 'shift_id': shiftId,
            if (status != null) 'status': status,
          },
        ),
        (data) => (data as List)
            .map((e) => Schedule.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<Schedule> create(Map<String, dynamic> body) => callApi<Schedule>(
        () => ApiClient.instance.dio.post(_path, data: body),
        (data) => Schedule.fromJson(data as Map<String, dynamic>),
      );

  Future<BulkScheduleResult> bulk(Map<String, dynamic> body) => callApi<BulkScheduleResult>(
        () => ApiClient.instance.dio.post('$_path/bulk', data: body),
        (data) => BulkScheduleResult.fromJson(data as Map<String, dynamic>),
      );

  Future<Schedule> update(int id, Map<String, dynamic> body) => callApi<Schedule>(
        () => ApiClient.instance.dio.put('$_path/$id', data: body),
        (data) => Schedule.fromJson(data as Map<String, dynamic>),
      );

  Future<void> delete(int id) => callApi<void>(
        () => ApiClient.instance.dio.delete('$_path/$id'),
        (_) => null,
      );
}

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(),
);
