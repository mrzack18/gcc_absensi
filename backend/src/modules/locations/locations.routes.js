const express = require('express');
const { ok, created } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireAdminOnly, requireRole } = require('../../middlewares/auth');
const service = require('./locations.service');
const { createSchema, updateSchema } = require('./locations.validation');

const router = express.Router();

router.use(authMiddleware);

// Read-only untuk owner & admin; tulis tetap khusus admin.
const canReadLocations = requireRole('admin', 'owner');

router.get('/', canReadLocations, async (req, res, next) => {
  try {
    const isActive =
      req.query.is_active === undefined
        ? undefined
        : req.query.is_active === 'true' || req.query.is_active === '1';
    const rows = await service.list({ isActive });
    return ok(res, rows);
  } catch (e) { next(e); }
});

router.get('/:id', canReadLocations, async (req, res, next) => {
  try {
    const row = await service.getById(parseInt(req.params.id, 10));
    if (!row) throw notFound('Lokasi tidak ditemukan');
    return ok(res, row);
  } catch (e) { next(e); }
});

router.post('/', requireAdminOnly, async (req, res, next) => {
  try {
    const { value, error } = createSchema.validate(req.body);
    if (error) throw error;
    const row = await service.create(value);
    return created(res, row, 'Lokasi berhasil dibuat');
  } catch (e) { next(e); }
});

router.put('/:id', requireAdminOnly, async (req, res, next) => {
  try {
    const { value, error } = updateSchema.validate(req.body);
    if (error) throw error;
    const id = parseInt(req.params.id, 10);
    const existing = await service.getById(id);
    if (!existing) throw notFound('Lokasi tidak ditemukan');
    const row = await service.update(id, value);
    return ok(res, row, 'Lokasi berhasil diperbarui');
  } catch (e) { next(e); }
});

router.delete('/:id', requireAdminOnly, async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const ok2 = await service.remove(id);
    if (!ok2) throw notFound('Lokasi tidak ditemukan');
    return ok(res, null, 'Lokasi berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
