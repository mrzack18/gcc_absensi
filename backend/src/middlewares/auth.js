const { verify } = require('../utils/jwt');
const { unauthorized, forbidden } = require('../utils/errors');

function authMiddleware(req, _res, next) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return next(unauthorized('Missing token'));
  }
  const token = header.slice(7);
  try {
    const decoded = verify(token);
    req.user = {
      id: decoded.id,
      role: decoded.role,
      employee_id: decoded.employee_id || null,
    };
    console.log(`[AUTH] User ${req.user.id} role=${req.user.role} path=${req.path}`);
    return next();
  } catch (e) {
    return next(unauthorized('Invalid or expired token'));
  }
}

function requireRole(...roles) {
  return (req, _res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return next(forbidden('Role tidak diizinkan'));
    }
    return next();
  };
}

function requireAdmin(req, _res, next) {
  const allowed = ['admin', 'owner'];
  console.log(`[REQUIRE_ADMIN] user.role=${req.user?.role} allowed=${allowed} path=${req.path}`);
  if (!req.user || !allowed.includes(req.user.role)) {
    console.log(`[REQUIRE_ADMIN] DENIED for role: ${req.user?.role}`);
    return next(forbidden('Akses ditolak'));
  }
  console.log(`[REQUIRE_ADMIN] ALLOWED`);
  return next();
}

// Fitur khusus admin — owner tidak boleh akses (shift/jadwal/lokasi/owner).
function requireAdminOnly(req, _res, next) {
  if (!req.user || req.user.role !== 'admin') {
    console.log(`[REQUIRE_ADMIN_ONLY] DENIED for role: ${req.user?.role}`);
    return next(forbidden('Akses ditolak'));
  }
  return next();
}

module.exports = { authMiddleware, requireRole, requireAdmin, requireAdminOnly };
