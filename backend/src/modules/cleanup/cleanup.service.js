const fs = require('fs/promises');
const path = require('path');
const pool = require('../../config/db');
const env = require('../../config/env');
const logger = require('../../utils/logger');

/**
 * Hapus foto attendance yang lebih tua dari N hari (default 30) dari
 * filesystem, dan set kolom *_photo_path jadi NULL di DB.
 *
 * Aman untuk dijalankan ulang — kalau file sudah tidak ada di disk,
 * lewat saja (ENOENT tidak dianggap error).
 *
 * @returns {Promise<{deletedFiles: number, freedBytes: number, rowsUpdated: number, cutoffDate: string}>}
 */
async function purgeOldAttendancePhotos() {
  const days = env.cleanup.photoRetentionDays;
  const [cutoffRows] = await pool.query(
    `SELECT DATE_SUB(CURDATE(), INTERVAL ? DAY) AS cutoff`,
    [days]
  );
  const cutoffDate = cutoffRows[0].cutoff;

  const [rows] = await pool.query(
    `SELECT id, check_in_photo_path, check_out_photo_path
       FROM attendances
      WHERE date < ?
         AND (check_in_photo_path IS NOT NULL OR check_out_photo_path IS NOT NULL)
      LIMIT 1000`,
    [cutoffDate]
  );

  if (rows.length === 0) {
    logger.info({ cutoffDate, retentionDays: days }, 'photo cleanup: nothing to do');
    return { deletedFiles: 0, freedBytes: 0, rowsUpdated: 0, cutoffDate };
  }

  const uploadRoot = path.resolve(process.cwd(), env.upload.dir);
  let deletedFiles = 0;
  let freedBytes = 0;

  // Hapus file dulu
  for (const r of rows) {
    for (const rel of [r.check_in_photo_path, r.check_out_photo_path]) {
      if (!rel) continue;
      const full = path.join(uploadRoot, rel);
      try {
        const stat = await fs.stat(full);
        await fs.unlink(full);
        deletedFiles += 1;
        freedBytes += stat.size;
      } catch (e) {
        if (e.code !== 'ENOENT') {
          logger.warn({ path: rel, err: e.message }, 'photo cleanup: unlink failed');
        }
      }
    }
  }

  // Lalu null kolom di DB (di-tx supaya konsisten)
  const ids = rows.map((r) => r.id);
  const conn = await pool.getConnection();
  let rowsUpdated = 0;
  try {
    await conn.beginTransaction();
    const [res] = await conn.query(
      `UPDATE attendances
          SET check_in_photo_path = NULL,
              check_out_photo_path = NULL
        WHERE id IN (?) AND date < ?`,
      [ids, cutoffDate]
    );
    rowsUpdated = res.affectedRows || 0;
    await conn.commit();
  } catch (e) {
    await conn.rollback();
    throw e;
  } finally {
    conn.release();
  }

  const freedMB = (freedBytes / 1024 / 1024).toFixed(2);
  logger.info(
    { cutoffDate, retentionDays: days, deletedFiles, freedMB, rowsUpdated, candidates: rows.length },
    'photo cleanup done'
  );

  return { deletedFiles, freedBytes, rowsUpdated, cutoffDate };
}

module.exports = { purgeOldAttendancePhotos };
