import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Wrapper tipis untuk geolocator. Meminta izin jika belum & mengembalikan
/// koordinat saat ini, atau `null` bila gagal.
class LocationService {
  /// Meminta izin lokasi (foreground). Return true bila granted.
  Future<bool> ensurePermission() async {
    final status = await ph.Permission.locationWhenInUse.request();
    if (status.isGranted) return true;
    return false;
  }

  /// Pastikan service GPS aktif.
  Future<bool> ensureServiceEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  /// Ambil posisi saat ini. Throw [LocationException] bila gagal.
  Future<Position> getCurrent() async {
    final ok = await ensureServiceEnabled();
    if (!ok) {
      throw LocationException('Layanan lokasi tidak aktif. Nyalakan GPS.');
    }
    final granted = await ensurePermission();
    if (!granted) {
      throw LocationException('Izin lokasi ditolak.');
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      throw LocationException('Gagal membaca lokasi: $e');
    }
  }
}

class LocationException implements Exception {
  LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}
