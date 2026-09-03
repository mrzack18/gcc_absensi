import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/checklist_item.dart';

class ChecklistRepository {
  static const _path = '/api/admin/checklists';

  Future<List<ChecklistItem>> list() => callApi<List<ChecklistItem>>(
        () => ApiClient.instance.dio.get(_path),
        (data) => (data as List)
            .map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Future<ChecklistItem> create(Map<String, dynamic> body) => callApi<ChecklistItem>(
        () => ApiClient.instance.dio.post(_path, data: body),
        (data) => ChecklistItem.fromJson(data as Map<String, dynamic>),
      );

  Future<ChecklistItem> update(int id, Map<String, dynamic> body) => callApi<ChecklistItem>(
        () => ApiClient.instance.dio.put('$_path/$id', data: body),
        (data) => ChecklistItem.fromJson(data as Map<String, dynamic>),
      );

  Future<ChecklistItem> toggle(int id) => callApi<ChecklistItem>(
        () => ApiClient.instance.dio.patch('$_path/$id/toggle'),
        (data) => ChecklistItem.fromJson(data as Map<String, dynamic>),
      );

  Future<void> delete(int id) => callApi<void>(
        () => ApiClient.instance.dio.delete('$_path/$id'),
        (_) => null,
      );
}

final checklistRepositoryProvider = Provider<ChecklistRepository>(
  (ref) => ChecklistRepository(),
);
