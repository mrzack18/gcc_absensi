const ExifParser = require('exif-parser');
const { badRequest } = require('./errors');

const MAX_AGE_MIN = 5;

/**
 * Parse EXIF dari buffer foto dan pastikan timestamp foto masih dalam window
 * MAX_AGE_MIN menit (±5 menit) dari waktu server.
 *
 * Catatan timezone: EXIF DateTimeOriginal adalah string waktu LOKAL kamera
 * (tanpa informasi timezone), tapi exif-parser mengonversinya ke epoch dengan
 * menganggapnya UTC. Untuk menyamakan dengan `Date.now()` (UTC ms server),
 * kita geser epoch EXIF sebesar offset timezone server.
 *
 * Asumsi: kamera HP & server berada di zona waktu yang sama. Untuk setup
 * multi-region, perlu dikirim offset EXIF SubsecTime atau TZInfo.
 *
 * Throws HttpError(400) bila EXIF tidak ada atau timestamp di luar window.
 *
 * @param {Buffer} buffer
 * @returns {Promise<{takenAt: Date}>}
 */
async function validatePhotoExif(buffer) {
  if (!buffer || buffer.length < 4) {
    throw badRequest('File foto kosong atau rusak', 'INVALID_PHOTO');
  }
  let parser;
  try {
    parser = ExifParser.create(buffer);
  } catch (_) {
    throw badRequest('Foto tidak memiliki data EXIF yang dapat dibaca', 'NO_EXIF');
  }
  let result;
  try {
    result = parser.parse();
  } catch (_) {
    throw badRequest('EXIF foto tidak valid', 'BAD_EXIF');
  }

  if (!result || !result.tags) {
    throw badRequest('Foto tidak memiliki metadata EXIF (kemungkinan dari galeri)', 'NO_EXIF');
  }

  const tags = result.tags;
  const ts =
    tags.DateTimeOriginal || tags.CreateDate || tags.ModifyDate;
  if (!ts || typeof ts !== 'number') {
    throw badRequest(
      'EXIF tidak memuat waktu jepret (DateTimeOriginal). ' +
      'Pastikan opsi "sertakan lokasi & tanggal" aktif di kamera HP.',
      'NO_EXIF_TIMESTAMP'
    );
  }

  // exif-parser menyimpan epoch dengan asumsi UTC. EXIF DateTimeOriginal
  // sebenarnya adalah wall-clock lokal kamera. Kita geser epoch agar
  // representasi UTC-nya sesuai dengan jam lokal server.
  // getTimezoneOffset(): negatif untuk zona timur (mis. WIB = -420).
  // Shift = -tzOff*60 detik (= +25200 detik untuk WIB).
  const tzOffsetMin = new Date().getTimezoneOffset();
  const takenAtEpochMs = (ts + tzOffsetMin * 60) * 1000;
  const takenAt = new Date(takenAtEpochMs);

  if (isNaN(takenAt.getTime())) {
    throw badRequest('Timestamp EXIF tidak dapat di-parse', 'BAD_EXIF_TIMESTAMP');
  }

  const ageMs = Date.now() - takenAt.getTime();
  const maxAgeMs = MAX_AGE_MIN * 60 * 1000;
  if (Math.abs(ageMs) > maxAgeMs) {
    const direction = ageMs > 0 ? 'lama' : 'mendatang';
    const minutes = Math.round(Math.abs(ageMs) / 60000);
    throw badRequest(
      `Timestamp foto terlalu ${direction} (${minutes} menit). Batas ${MAX_AGE_MIN} menit.`,
      'EXIF_OUT_OF_WINDOW'
    );
  }

  return { takenAt };
}

function hasExifTimestamp(buffer) {
  try {
    const p = ExifParser.create(buffer);
    const r = p.parse();
    return Boolean(r && r.tags && (r.tags.DateTimeOriginal || r.tags.CreateDate || r.tags.ModifyDate));
  } catch (_) {
    return false;
  }
}

module.exports = { validatePhotoExif, hasExifTimestamp, MAX_AGE_MIN };
