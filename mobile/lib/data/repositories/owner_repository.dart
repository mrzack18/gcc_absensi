import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/api_client.dart';
import '../models/owner.dart';

class OwnerRepository {
  static const _base = '/api/admin/owners';

  Future<List<Owner>> list({String? q, int page = 1, int limit = 20}) async {
    final resp = await ApiClient.instance.dio.get(
      _base,
      queryParameters: {
        if (q != null && q.isNotEmpty) 'q': q,
        'page': page,
        'limit': limit,
      },
    );
    final data = resp.data['data'];
    final rows = data['rows'] as List;
    return rows.map((e) => Owner.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Owner> getById(int id) async {
    final resp = await ApiClient.instance.dio.get('$_base/$id');
    return Owner.fromJson(resp.data['data'] as Map<String, dynamic>);
  }

  Future<Owner> create({required String name, required String email, required String password}) async {
    final resp = await ApiClient.instance.dio.post(
      _base,
      data: {'name': name, 'email': email, 'password': password},
    );
    return Owner.fromJson(resp.data['data'] as Map<String, dynamic>);
  }

  Future<Owner> update(int id, {String? name, String? email, String? password}) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (email != null) data['email'] = email;
    if (password != null && password.isNotEmpty) data['password'] = password;
    final resp = await ApiClient.instance.dio.put('$_base/$id', data: data);
    return Owner.fromJson(resp.data['data'] as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await ApiClient.instance.dio.delete('$_base/$id');
  }
}

final ownerRepositoryProvider = Provider<OwnerRepository>((ref) => OwnerRepository());
