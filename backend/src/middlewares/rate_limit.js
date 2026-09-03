const rateLimit = require('express-rate-limit');
const { fail } = require('../utils/response');

/** Wrapper untuk express-rate-limit agar responnya konsisten dengan format JSON kita. */
function rateLimitJson(opts) {
  return rateLimit({
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    handler: (_req, res) =>
      res.status(429).json({
        success: false,
        message: 'Terlalu banyak percobaan. Coba lagi dalam beberapa menit.',
        code: 'RATE_LIMITED',
      }),
    ...opts,
  });
}

const loginLimiter = rateLimitJson({
  windowMs: 60 * 1000, // 1 menit
  max: 10,
});

const attendanceLimiter = rateLimitJson({
  windowMs: 60 * 1000,
  max: 20,
});

module.exports = { loginLimiter, attendanceLimiter };
