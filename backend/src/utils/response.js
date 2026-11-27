const ok = (res, data = null, message = 'OK') =>
  res.status(200).json({ success: true, message, data });

const created = (res, data = null, message = 'Created') =>
  res.status(201).json({ success: true, message, data });

const fail = (res, status, message, code = null) =>
  res.status(status).json({ success: false, message, code });

const paginated = (res, { rows, total, page, limit }) =>
  res.status(200).json({
    success: true,
    message: 'OK',
    data: { rows, total, page, limit, total_pages: Math.ceil(total / limit) },
  });

module.exports = { ok, created, fail, paginated };
