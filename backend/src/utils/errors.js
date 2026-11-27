class HttpError extends Error {
  constructor(status, message, code = null) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

const badRequest = (msg, code) => new HttpError(400, msg, code);
const unauthorized = (msg = 'Unauthorized') => new HttpError(401, msg, 'UNAUTHORIZED');
const forbidden = (msg = 'Forbidden') => new HttpError(403, msg, 'FORBIDDEN');
const notFound = (msg = 'Not found') => new HttpError(404, msg, 'NOT_FOUND');
const conflict = (msg, code) => new HttpError(409, msg, code);
const unprocessable = (msg, code) => new HttpError(422, msg, code);
const internal = (msg = 'Internal server error') => new HttpError(500, msg, 'INTERNAL');

module.exports = {
  HttpError,
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  unprocessable,
  internal,
};
