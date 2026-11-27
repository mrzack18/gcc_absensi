/// Normalisasi pesan error API menjadi bahasa manusia.
///
/// `ApiException.toString()` menghasilkan `ApiException(403): <pesan>` —
/// jangan tampilkan mentah ke user, pakai [message] untuk mengambil
/// bagian pesannya saja.
abstract class AppErrors {
  static final _apiPattern = RegExp(r'^ApiException\(\d*\):\s*(.*)$');

  static String message(Object e) {
    final s = e.toString().trim();
    final m = _apiPattern.firstMatch(s);
    if (m != null) {
      final msg = m.group(1)?.trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return s;
  }
}
