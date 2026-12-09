function publicBaseUrl(req) {
  return `${req.protocol}://${req.get('host')}`;
}

module.exports = { publicBaseUrl };