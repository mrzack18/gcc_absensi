const logger = require('../utils/logger');
const { HttpError } = require('../utils/errors');

function errorMiddleware(err, req, res, _next) {
  if (err instanceof HttpError) {
    return res
      .status(err.status)
      .json({ success: false, message: err.message, code: err.code });
  }

  // Joi validation error
  if (err.isJoi) {
    return res.status(400).json({
      success: false,
      message: err.message,
      code: 'VALIDATION_ERROR',
      details: err.details,
    });
  }

  logger.error({ err }, 'Unhandled error');
  return res
    .status(500)
    .json({ success: false, message: 'Internal server error', code: 'INTERNAL' });
}

module.exports = errorMiddleware;
