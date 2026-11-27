import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/location.dart';

class LocationRepository {
  static const _path = '/api/admin/locations';

  Future<List<OfficeLocation>> list() => callApi<List<OfficeLocation>>(
        () => ApiClient.instance.dio.get(_path),
        (data) => (data as List)
            .map((e) => OfficeLocation.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<OfficeLocation> create(Map<String, dynamic> body) => callApi<OfficeLocation>(
        () => ApiClient.instance.dio.post(_path, data: body),
        (data) => OfficeLocation.fromJson(data as Map<String, dynamic>),
      );

  Future<OfficeLocation> update(int id, Map<String, dynamic> body) => callApi<OfficeLocation>(
        () => ApiClient.instance.dio.put('$_path/$id', data: body),
        (data) => OfficeLocation.fromJson(data as Map<String, dynamic>),
      );

  Future<void> delete(int id) => callApi<void>(
        () => ApiClient.instance.dio.delete('$_path/$id'),
        (_) => null,
      );
}

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepository(),
);
