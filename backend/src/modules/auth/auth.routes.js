const express = require('express');
const authService = require('./auth.service');
const { ok } = require('../../utils/response');
const { authMiddleware } = require('../../middlewares/auth');
const { loginLimiter } = require('../../middlewares/rate_limit');
const { loginSchema } = require('./auth.validation');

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

module.exports = router;
