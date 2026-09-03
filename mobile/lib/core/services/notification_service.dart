import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stub service untuk push notification.
///
/// Saat ini SERVICE INI NONAKTIF. Untuk mengaktifkan FCM:
///  1. Buat Firebase project di https://console.firebase.google.com/
///  2. Tambahkan Android app dengan package `com.gcc.gcc_absensi`
///     dan download `google-services.json` ke `mobile/android/app/`
///  3. (Opsional) Tambahkan iOS app dan download `GoogleService-Info.plist`
///     ke `mobile/ios/Runner/`
///  4. Tambahkan deps di pubspec.yaml:
///        firebase_core: ^3.6.0
///        firebase_messaging: ^15.1.3
///  5. Implementasikan [init] dan [getToken] di bawah ini dengan API asli.
///
/// Setelah aktif, [registerTokenWithBackend] akan mengirim token ke
/// `POST /api/me/fcm-token` agar backend bisa mengirim push reminder.
class NotificationService {
  /// Dipanggil sekali saat app boot (setelah login).
  Future<void> init() async {
    // TODO: when Firebase is set up, replace stub with:
    //   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    //   await FirebaseMessaging.instance.requestPermission();
  }

  /// Mengambil FCM token saat ini. Mengembalikan null jika FCM belum diaktifkan.
  Future<String?> getToken() async {
    // TODO: when Firebase is set up, replace stub with:
    //   return await FirebaseMessaging.instance.getToken();
    return null;
  }

  /// Setup listener untuk foreground + background messages.
  void onMessage(void Function(Map<String, dynamic> data) handler) {
    // TODO: when Firebase is set up, replace stub with:
    //   FirebaseMessaging.onMessage.listen((msg) => handler(msg.data));
  }

  /// Tulis log ringkas ke file lokal agar development tanpa Firebase
  /// tidak menghilangkan jejak audit.
  Future<void> _log(String msg) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File(p.join(dir.path, 'notifications.log'));
      final ts = DateTime.now().toIso8601String();
      await f.writeAsString('$ts  $msg\n', mode: FileMode.append, flush: true);
    } catch (_) {}
  }

  /// Daftarkan token ke backend. Return true jika sukses.
  Future<bool> registerTokenWithBackend({required String apiBase, required String token}) async {
    // Placeholder. Backend endpoint siap di /api/me/fcm-token.
    await _log('would register token to $apiBase: ${token.substring(0, 8)}...');
    return false;
  }
}
