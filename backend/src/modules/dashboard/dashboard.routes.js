const express = require('express');
const { ok } = require('../../utils/response');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const service = require('./dashboard.service');

const router = express.Router();
router.use(authMiddleware, requireRole('admin'));

router.get('/', async (req, res, next) => {
  try {
    const data = await service.summary({
      date: req.query.date,
      shiftId: req.query.shift_id ? parseInt(req.query.shift_id, 10) : undefined,
      employeeId: req.query.employee_id ? parseInt(req.query.employee_id, 10) : undefined,
    });
    return ok(res, data);
  } catch (e) { next(e); }
});

module.exports = router;
