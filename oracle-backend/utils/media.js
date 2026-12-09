const path = require('path');

const config = require('../config');
const { detectMime } = require('./mime');

const videoHostRe = /(youtube\.com|youtu\.be|tiktok\.com|vm\.tiktok\.com|instagram\.com|facebook\.com|twitter\.com|x\.com|vimeo\.com|reddit\.com)/i;
const mediaExtRe = /\.(mp3|mp4|m4a|aac|wav|ogg|opus|webm|mov|flac|mkv|mka)(\?|#|$)/i;
const nonAudioExtRe = /\.(?:html?|php|phtml|js|mjs|cjs|css|json|xml|txt|md|csv|ya?ml|png|jpe?g|gif|webp|bmp|svg|ico|pdf|zip|rar|7z|gz|tgz|exe|dmg|pkg|apk|doc|docx|xls|xlsx|ppt|pptx)$/i;

const audioProxyMimeByExt = {
  '.mp3': 'audio/mpeg', '.wav': 'audio/wav', '.m4a': 'audio/mp4',
  '.ogg': 'audio/ogg', '.webm': 'audio/webm',
  '.aac': 'audio/aac', '.oga': 'audio/ogg', '.opus': 'audio/ogg',
  '.flac': 'audio/flac', '.m4b': 'audio/mp4', '.mka': 'audio/x-matroska',
};

function proxyAudioMime(pathname, contentType) {
  const ext = path.extname(String(pathname || '')).toLowerCase();
  const fromExt = audioProxyMimeByExt[ext];
  if (fromExt) return fromExt;
  const ct = String(contentType || '').split(';')[0].trim().toLowerCase();
  return /^audio\/[a-z0-9.+-]+$/i.test(ct) ? ct : null;
}

/**
 * Find an explicit audio/media URL referenced by a non-media page.
 * Supports og:audio, twitter:player:stream, <audio src>, <source src> and
 * JSON-LD contentUrl. Never returns the page URL itself.
 */
function extractMediaUrlFromHtml(html, pageUrl) {
  if (!html || typeof html !== 'string') return null;
  const cheerio = require('cheerio');
  const $ = cheerio.load(html);
  const candidates = [];
  const addCandidate = (value) => {
    if (!value) return;
    const raw = String(value).trim().split(/\s+/)[0];
    if (!raw) return;
    try {
      const resolved = new URL(raw, pageUrl);
      if (resolved.protocol === 'http:' || resolved.protocol === 'https:') {
        candidates.push(resolved.toString());
      }
    } catch (_) { /* ignore malformed reference */ }
  };

  $('meta[property="og:audio"], meta[name="og:audio"], ' +
    'meta[property="twitter:player:stream"], meta[name="twitter:player:stream"]')
    .each((_, el) => addCandidate($(el).attr('content')));
  $('audio[src], source[src], a[href]').each((_, el) => {
    addCandidate($(el).attr('src'));
    addCandidate($(el).attr('href'));
  });

  // Regex scanner for embedded media links (e.g. MyInstants play('...') calls, /media/sounds/...)
  const mediaMatches = html.match(/(?:https?:\/\/[^"'\s<>]+\.(?:mp3|wav|m4a|ogg|opus))|(?:\/media\/sounds\/[^"'\s<>]+\.(?:mp3|wav|m4a|ogg|opus))/gi);
  if (mediaMatches) {
    for (const m of mediaMatches) addCandidate(m);
  }

  $('script[type="application/ld+json"]').each((_, el) => {
    let data;
    try { data = JSON.parse($(el).html() || $(el).text() || ''); }
    catch (_) { return; }
    const visit = (node, depth) => {
      if (depth > 12 || !node || typeof node !== 'object') return;
      if (Array.isArray(node)) {
        for (const item of node) visit(item, depth + 1);
        return;
      }
      if (typeof node.contentUrl === 'string') addCandidate(node.contentUrl);
      if (typeof node.url === 'string' && mediaExtRe.test(node.url)) addCandidate(node.url);
      for (const key of Object.keys(node)) {
        if (key !== 'contentUrl') visit(node[key], depth + 1);
      }
    };
    visit(data, 0);
  });

  if (candidates.length === 0) return null;
  const unique = [...new Set(candidates)];
  return unique.find((u) => {
    try { return mediaExtRe.test(new URL(u).pathname); } catch (_) { return false; }
  }) || unique[0];
}

async function downloadDirect(url) {
  const response = await fetch(url, {
    headers: { 'User-Agent': config.userAgent },
    signal: AbortSignal.timeout(60000),
    redirect: 'follow',
  });
  if (!response.ok) throw new Error(`download failed with HTTP ${response.status}`);
  const declared = parseInt(response.headers.get('content-length') || '0', 10);
  if (declared > config.maxUploadMb * 1024 * 1024) {
    throw new Error(`File too large (max ${config.maxUploadMb}MB)`);
  }
  const buffer = Buffer.from(await response.arrayBuffer());
  if (buffer.length > config.maxUploadMb * 1024 * 1024) {
    throw new Error(`File too large (max ${config.maxUploadMb}MB)`);
  }
  return { buffer, mimeType: detectMime(new URL(url).pathname, response.headers.get('content-type')) };
}

module.exports = {
  videoHostRe,
  mediaExtRe,
  nonAudioExtRe,
  proxyAudioMime,
  extractMediaUrlFromHtml,
  downloadDirect,
};