import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/storage/secure_store.dart';
import '../../../data/models/user.dart';
import '../../../data/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());

/// State otentikasi: null = belum login (loading), AuthUser = sudah login.
class AuthState {
  AuthState({this.user, this.loading = false, this.error});
  final AuthUser? user;
  final bool loading;
  final String? error;

  AuthState copyWith({AuthUser? user, bool? loading, String? error, bool clearError = false}) =>
      AuthState(
        user: user ?? this.user,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo) : super(AuthState());

  final AuthRepository _repo;

  /// Restore sesi dari token di storage. Dipanggil saat app boot.
  Future<void> bootstrap() async {
    final token = await SecureStore.instance.readToken();
    if (token == null || token.isEmpty) {
      state = AuthState();
      return;
    }
    try {
      final user = await _repo.me();
      state = AuthState(user: user);
    } catch (_) {
      // Token invalid / kadaluarsa → bersihkan.
      await _repo.logout();
      state = AuthState();
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await _repo.login(email, password);
      state = AuthState(user: result.user);
      // Best-effort: daftarkan FCM token ke backend (no-op jika belum Firebase-ready)
      final notif = NotificationService();
      await notif.init();
      final token = await notif.getToken();
      if (token != null) {
        await notif.registerTokenWithBackend(
          apiBase: AppConfig.apiBaseUrl,
          token: token,
        );
      }
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = AuthState();
  }

  void updateUserPhone(String phone) {
    if (state.user == null) return;
    state = AuthState(
      user: AuthUser(
        id: state.user!.id,
        name: state.user!.name,
        email: state.user!.email,
        role: state.user!.role,
        phone: phone,
        employeeId: state.user!.employeeId,
        employeeCode: state.user!.employeeCode,
      ),
    );
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.read(authRepositoryProvider));
});
