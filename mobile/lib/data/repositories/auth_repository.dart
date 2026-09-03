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

  Future<void> logout() async {
    await SecureStore.instance.deleteToken();
  }
}
