const express = require('express');
const { ok, created, paginated } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireRole } = require('../../middlewares/auth');
const service = require('./employees.service');
const { createSchema, updateSchema } = require('./employees.validation');

const router = express.Router();

router.use(authMiddleware, requireRole('admin'));

router.get('/', async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const result = await service.list({
      q: req.query.q || undefined,
      status: req.query.status || undefined,
      page,
      limit,
    });
    return paginated(res, result);
  } catch (e) { next(e); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const row = await service.getById(parseInt(req.params.id, 10));
    if (!row) throw notFound('Pegawai tidak ditemukan');
    return ok(res, row);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const { value, error } = createSchema.validate(req.body);
    if (error) throw error;
    const row = await service.create(value);
    return created(res, row, 'Pegawai berhasil dibuat');
  } catch (e) { next(e); }
});

router.put('/:id', async (req, res, next) => {
  try {
    const { value, error } = updateSchema.validate(req.body);
    if (error) throw error;
    const id = parseInt(req.params.id, 10);
    const existing = await service.getById(id);
    if (!existing) throw notFound('Pegawai tidak ditemukan');
    const row = await service.update(id, value);
    return ok(res, row, 'Pegawai berhasil diperbarui');
  } catch (e) { next(e); }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const ok2 = await service.remove(id);
    if (!ok2) throw notFound('Pegawai tidak ditemukan');
    return ok(res, null, 'Pegawai berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
