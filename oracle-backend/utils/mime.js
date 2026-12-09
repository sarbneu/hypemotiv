const path = require('path');

const config = require('../config');

function detectMime(fileName, contentType) {
  const ext = path.extname(String(fileName || '')).toLowerCase();
  const fromExt = config.mimeByExt[ext];
  const ct = contentType ? contentType.split(';')[0].trim().toLowerCase() : '';
  const isGeneric = !ct || ct === 'application/octet-stream' || ct === 'binary/octet-stream';
  if (!isGeneric && /^[a-z]+\/[a-z0-9.+-]+$/i.test(ct)) return ct;
  return fromExt || ct || 'application/octet-stream';
}

module.exports = { detectMime };