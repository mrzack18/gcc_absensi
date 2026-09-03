import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/employee.dart';

class EmployeeListResult {
  EmployeeListResult({required this.rows, required this.total, required this.page});
  final List<Employee> rows;
  final int total;
  final int page;
}

class EmployeeRepository {
  static const _path = '/api/admin/employees';

  Future<EmployeeListResult> list({String? q, String? status, int page = 1, int limit = 50}) =>
      callApi<EmployeeListResult>(
        () => ApiClient.instance.dio.get(
          _path,
          queryParameters: {
            if (q != null && q.isNotEmpty) 'q': q,
            if (status != null && status.isNotEmpty) 'status': status,
            'page': page,
            'limit': limit,
          },
        ),
        (data) {
          final rows = (data['rows'] as List)
              .map((e) => Employee.fromJson(e as Map<String, dynamic>))
              .toList();
          return EmployeeListResult(
            rows: rows,
            total: (data['total'] as int?) ?? rows.length,
            page: (data['page'] as int?) ?? page,
          );
        },
      );

  Future<Employee> create(Map<String, dynamic> body) => callApi<Employee>(
        () => ApiClient.instance.dio.post(_path, data: body),
        (data) => Employee.fromJson(data as Map<String, dynamic>),
      );

  Future<Employee> update(int id, Map<String, dynamic> body) => callApi<Employee>(
        () => ApiClient.instance.dio.put('$_path/$id', data: body),
        (data) => Employee.fromJson(data as Map<String, dynamic>),
      );

  Future<void> delete(int id) => callApi<void>(
        () => ApiClient.instance.dio.delete('$_path/$id'),
        (_) => null,
      );
}

final employeeRepositoryProvider = Provider<EmployeeRepository>(
  (ref) => EmployeeRepository(),
);
