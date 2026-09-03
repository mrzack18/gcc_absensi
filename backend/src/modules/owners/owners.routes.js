const express = require('express');
const { ok, created } = require('../../utils/response');
const { notFound } = require('../../utils/errors');
const { authMiddleware, requireAdminOnly } = require('../../middlewares/auth');
const service = require('./owners.service');

const router = express.Router();
router.use(authMiddleware, requireAdminOnly);

// GET /api/admin/owners — list
router.get('/', async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const result = await service.list({
      q: req.query.q,
      page,
      limit,
    });
    return ok(res, result);
  } catch (e) { next(e); }
});

// GET /api/admin/owners/:id — detail
router.get('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) throw notFound('ID tidak valid');
    const owner = await service.getById(id);
    if (!owner) throw notFound('Owner tidak ditemukan');
    return ok(res, owner);
  } catch (e) { next(e); }
});

// POST /api/admin/owners — create
router.post('/', async (req, res, next) => {
  try {
    const { name, email, password } = req.body;
    if (!name || !name.trim()) throw notFound('Nama wajib diisi');
    if (!email || !email.trim()) throw notFound('Email wajib diisi');
    if (!password || password.length < 6) throw notFound('Password minimal 6 karakter');
    const owner = await service.create({ name: name.trim(), email: email.trim(), password });
    return created(res, owner, 'Owner berhasil dibuat');
  } catch (e) { next(e); }
});

// PUT /api/admin/owners/:id — update
router.put('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) throw notFound('ID tidak valid');
    const { name, email, password } = req.body;
    const data = {};
    if (name !== undefined) data.name = name.trim();
    if (email !== undefined) data.email = email.trim();
    if (password !== undefined) data.password = password;
    const owner = await service.update(id, data);
    return ok(res, owner, 'Owner berhasil diupdate');
  } catch (e) { next(e); }
});

// DELETE /api/admin/owners/:id
router.delete('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) throw notFound('ID tidak valid');
    await service.remove(id);
    return ok(res, null, 'Owner berhasil dihapus');
  } catch (e) { next(e); }
});

module.exports = router;
