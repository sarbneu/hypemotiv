const express = require('express');

const config = require('../config');
const { nonAudioExtRe, proxyAudioMime } = require('../utils/media');
const { searchSounds } = require('../services/sounds');

const router = express.Router();

// ---------------------------------------------------------------------------
// CORS audio proxy. audioplayers on Flutter Web sets crossOrigin=anonymous;
// myinstants.com does not send Access-Control-Allow-Origin, so remote MP3s
// would be blocked in the browser. Only known audio hosts are allowed.
// ---------------------------------------------------------------------------
router.get('/sounds/proxy', async (req, res) => {
  let target;
  try {
    target = new URL(String(req.query.url || ''));
  } catch (_) {
    return res.status(400).json({ error: 'A valid url query parameter is required' });
  }
  if (!['http:', 'https:'].includes(target.protocol) ||
      (!config.audioProxyAllowAll && !config.audioProxyHosts.has(target.hostname))) {
    return res.status(403).json({ error: 'Audio host is not allowed' });
  }
  if (nonAudioExtRe.test(target.pathname)) {
    return res.status(415).json({ error: 'Only audio URLs are allowed' });
  }
  try {
    const upstream = await fetch(target, {
      headers: { 'User-Agent': config.userAgent },
      signal: AbortSignal.timeout(12000),
      redirect: 'follow',
    });
    if (!upstream.ok) return res.status(502).json({ error: `Upstream HTTP ${upstream.status}` });
    const declared = parseInt(upstream.headers.get('content-length') || '0', 10);
    if (declared > config.maxUploadMb * 1024 * 1024) {
      return res.status(413).json({ error: `Audio too large (max ${config.maxUploadMb}MB)` });
    }
    const bytes = Buffer.from(await upstream.arrayBuffer());
    if (bytes.length > config.maxUploadMb * 1024 * 1024) {
      return res.status(413).json({ error: `Audio too large (max ${config.maxUploadMb}MB)` });
    }
    const mime = proxyAudioMime(target.pathname, upstream.headers.get('content-type'));
    if (!mime) {
      return res.status(415).json({
        error: 'Upstream content is not audio',
        details: 'Expected an audio/* content type or a recognized audio extension',
      });
    }
    res.set('Content-Type', mime);
    res.set('Content-Length', String(bytes.length));
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Cache-Control', 'public, max-age=86400');
    return res.send(bytes);
  } catch (err) {
    return res.status(502).json({ error: 'Could not fetch audio', details: err.message });
  }
});

router.get('/sounds', async (req, res) => {
  res.set('Cache-Control', 'public, max-age=300');
  const q = String(req.query.q || '').trim().slice(0, 80);
  const requested = parseInt(req.query.limit, 10);
  const limit = Number.isFinite(requested) ? Math.min(Math.max(requested, 1), 100) : 50;

  const { sounds, source } = await searchSounds({ q, limit });
  res.json({ success: true, sounds, source });
});

module.exports = router;