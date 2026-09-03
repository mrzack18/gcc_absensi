import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/shift.dart';

class ShiftRepository {
  static const _path = '/api/admin/shifts';

  Future<List<Shift>> list() => callApi<List<Shift>>(
        () => ApiClient.instance.dio.get(_path),
        (data) => (data as List)
            .map((e) => Shift.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<Shift> create(Map<String, dynamic> body) => callApi<Shift>(
        () => ApiClient.instance.dio.post(_path, data: body),
        (data) => Shift.fromJson(data as Map<String, dynamic>),
      );

  Future<Shift> update(int id, Map<String, dynamic> body) => callApi<Shift>(
        () => ApiClient.instance.dio.put('$_path/$id', data: body),
        (data) => Shift.fromJson(data as Map<String, dynamic>),
      );

  Future<void> delete(int id) => callApi<void>(
        () => ApiClient.instance.dio.delete('$_path/$id'),
        (_) => null,
      );
}

final shiftRepositoryProvider = Provider<ShiftRepository>(
  (ref) => ShiftRepository(),
);
