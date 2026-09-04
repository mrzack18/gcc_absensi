const express = require('express');
const authService = require('./auth.service');
const { ok } = require('../../utils/response');
const { authMiddleware } = require('../../middlewares/auth');
const { loginLimiter } = require('../../middlewares/rate_limit');
const { loginSchema, profileSchema } = require('./auth.validation');

const router = express.Router();

router.post('/login', loginLimiter, async (req, res, next) => {
  try {
    const { value, error } = loginSchema.validate(req.body);
    if (error) throw error;
    const result = await authService.login(value);
    return ok(res, result, 'Login berhasil');
  } catch (e) {
    next(e);
  }
});

router.get('/me', authMiddleware, async (req, res, next) => {
  try {
    const user = await authService.me(req.user.id);
    return ok(res, user);
  } catch (e) {
    next(e);
  }
});

router.put('/password', authMiddleware, async (req, res, next) => {
  try {
    const { old_password, new_password } = req.body;
    if (!old_password || !new_password) {
      const { badRequest } = require('../../utils/errors');
      throw badRequest('Password lama dan baru wajib diisi');
    }
    await authService.updatePassword(req.user.id, old_password, new_password);
    return ok(res, null, 'Password berhasil diubah');
  } catch (e) {
    next(e);
  }
});

router.put('/profile', authMiddleware, async (req, res, next) => {
  try {
    const { value, error } = profileSchema.validate(req.body);
    if (error) throw error;
    await authService.updateProfile(req.user.id, value);
    return ok(res, null, 'Profil berhasil diupdate');
  } catch (e) {
    next(e);
  }
});

module.exports = router;
