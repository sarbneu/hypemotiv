function jsonError(res, status, error, extra) {
  return res.status(status).json({ success: false, error, ...(extra || {}) });
}

// Express error handler (must keep the four arguments).
function errorHandler(err, req, res, next) {
  console.error('[server] unhandled middleware error:', err.message);
  if (res.headersSent) return next(err);
  return jsonError(res, err.status || 400, err.message || 'Bad request');
}

module.exports = { jsonError, errorHandler };