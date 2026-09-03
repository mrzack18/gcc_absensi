const express = require('express');
const { ok } = require('../../utils/response');
const { badRequest } = require('../../utils/errors');
const { authMiddleware } = require('../../middlewares/auth');
const pool = require('../../config/db');

const router = express.Router();
router.use(authMiddleware);

router.post('/fcm-token', async (req, res, next) => {
  try {
    const token = (req.body.token || '').toString().trim();
    const platform = (req.body.platform || 'android').toString();
    if (!token || token.length < 20) {
      throw badRequest('Token FCM tidak valid', 'BAD_TOKEN');
    }
    if (!['android', 'ios', 'web'].includes(platform)) {
      throw badRequest('Platform harus android/ios/web', 'BAD_PLATFORM');
    }
    // Upsert: kalau token sudah ada di user lain, pindah; kalau sudah ada untuk user ini, update.
    await pool.query(
      `INSERT INTO device_tokens (user_id, fcm_token, platform)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), platform = VALUES(platform)`,
      [req.user.id, token, platform]
    );
    return ok(res, null, 'Token FCM terdaftar');
  } catch (e) { next(e); }
});

router.delete('/fcm-token', async (req, res, next) => {
  try {
    const token = (req.body.token || '').toString().trim();
    if (!token) throw badRequest('Token wajib diisi', 'BAD_TOKEN');
    await pool.query('DELETE FROM device_tokens WHERE user_id = ? AND fcm_token = ?', [
      req.user.id,
      token,
    ]);
    return ok(res, null, 'Token FCM dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
