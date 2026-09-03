import '../../core/http/api_client.dart';
import '../../core/storage/secure_store.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository();

  Future<({String token, AuthUser user})> login(
      String email, String password) async {
    final result = await callApi<({String token, AuthUser user})>(
      () => ApiClient.instance.dio.post(
        '/api/auth/login',
        data: {'email': email, 'password': password},
      ),
      (data) {
        final token = (data['token'] as String);
        final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
        return (token: token, user: user);
      },
    );
    await SecureStore.instance.writeToken(result.token);
    return result;
  }

  Future<AuthUser> me() async {
    return callApi<AuthUser>(
      () => ApiClient.instance.dio.get('/api/auth/me'),
      (data) => AuthUser.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> updateProfile(String phone) async {
    await callApi<void>(
      () => ApiClient.instance.dio.put(
        '/api/auth/profile',
        data: {'phone': phone},
      ),
      (_) {},
    );
  }

  Future<void> updatePassword(String oldPassword, String newPassword) async {
    await callApi<void>(
      () => ApiClient.instance.dio.put(
        '/api/auth/password',
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
        },
      ),
      (_) {},
    );
  }

  Future<void> logout() async {
    await SecureStore.instance.deleteToken();
  }
}
