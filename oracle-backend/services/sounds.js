const config = require('../config');
const {
  bundledSounds,
  fetchVercelSounds,
  parseInstantsHtml,
} = require('../utils/sounds');

/**
 * Search myinstants.com with a few candidate URLs, then merge the optional
 * public Vercel deployment. Falls back to bundled sounds when everything fails.
 */
async function searchSounds({ q, limit }) {
  let sounds = [];
  let source = 'bundled';
  const enc = encodeURIComponent(q);
  // `/en/` is a dead URL (404). The homepage and these alternates are live.
  const candidates = q
    ? [
        `${config.myinstants}/en/search/?name=${enc}`,
        `${config.myinstants}/search/?name=${enc}`,
        `${config.myinstants}/index/us/?name=${enc}`,
      ]
    : [
        `${config.myinstants}/`,
        `${config.myinstants}/en/index/np/`,
        `${config.myinstants}/index/us/`,
      ];

  for (const url of candidates) {
    try {
      const response = await fetch(url, {
        headers: { 'User-Agent': config.userAgent, 'Accept-Language': 'en-US,en;q=0.9' },
        signal: AbortSignal.timeout(9000),
        redirect: 'follow',
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      const found = parseInstantsHtml(await response.text(), q || 'trending');
      if (found.length > 0) {
        sounds = found;
        source = 'live';
        break;
      }
    } catch (err) {
      console.warn('[sounds] scrape candidate failed:', url, '->', err.message);
    }
  }

  // Optional public Vercel sound deployment (set VERCEL_SOUNDS_URL in .env).
  try {
    const vercel = await fetchVercelSounds(q);
    if (vercel.length > 0) {
      const seen = new Set(sounds.map((s) => s.url));
      for (const item of vercel) {
        if (!seen.has(item.url)) {
          sounds.push(item);
          seen.add(item.url);
        }
      }
      source = 'live';
    }
  } catch (err) {
    console.warn('[sounds] vercel source unavailable:', err.message);
  }

  if (sounds.length === 0) {
    console.warn('[sounds] all live scrape endpoints unavailable; using bundled fallback');
    sounds = bundledSounds.filter((s) => !q ||
      s.name.toLowerCase().includes(q.toLowerCase()) ||
      s.url.toLowerCase().includes(q.toLowerCase()));
    if (sounds.length === 0) sounds = [...bundledSounds];
  }

  return { sounds: sounds.slice(0, limit), source };
}

module.exports = { searchSounds };