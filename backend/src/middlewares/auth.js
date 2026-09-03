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

module.exports = { authMiddleware, requireRole };
