/**
 * Haversine distance (meter) antara dua koordinat.
 */
function haversineMeters(lat1, lng1, lat2, lng2) {
  const toRad = (d) => (d * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(a));
}

/**
 * GPS accuracy tolerance (meter). Ditambahkan ke radius kantor
 * karena koordinat GPS HP bisa meleset sesuai akurasi perangkat.
 * Default: 30m (kompromi antara toleransi dan keamanan).
 */
const GPS_ACCURACY_TOLERANCE_M = parseInt(process.env.GPS_ACCURACY_TOLERANCE_M || '30', 10);

/** Cek apakah (lat, lng) berada dalam radius_meter (+ toleransi GPS) dari salah satu lokasi aktif. */
function findNearestWithinRadius(locations, lat, lng) {
  if (!Array.isArray(locations) || locations.length === 0) return null;
  let best = null;
  for (const loc of locations) {
    const dist = haversineMeters(
      lat,
      lng,
      parseFloat(loc.latitude),
      parseFloat(loc.longitude)
    );
    const effectiveRadius = loc.radius_meter + GPS_ACCURACY_TOLERANCE_M;
    if (dist <= effectiveRadius && (best === null || dist < best.distance)) {
      best = {
        location_id: loc.id,
        name: loc.name,
        distance: Math.round(dist),
        radius_meter: loc.radius_meter,
      };
    }
  }
  return best;
}

module.exports = { haversineMeters, findNearestWithinRadius, GPS_ACCURACY_TOLERANCE_M };
