const path = require('path');

const cheerio = require('cheerio');

const config = require('../config');

// Bundled sound fallback — real myinstants MP3 URLs, all verified live
// (curl -I => 200 audio/mpeg) on 2026-11-18. Used when the live scrape is
// blocked, rate-limited or returns no parseable results.
const bundledSounds = [
  { name: 'Bruh Sound Effect #2', file: 'bruh-sound-effect-2.mp3' },
  { name: 'BRUH', file: 'movie_1.mp3' },
  { name: 'Roblox OOF (Death Sound)', file: 'roblox-death-sound_1.mp3' },
  { name: 'Airhorn Stadium (DJ Airhorn)', file: 'dj-airhorn-sound-effect-kingbeatz_1.mp3' },
  { name: 'Emotional Damage Meme', file: 'emotional-damage-meme.mp3' },
  { name: 'FBI Open Up', file: 'fbi-open-up-sfx.mp3' },
  { name: 'Vine Boom', file: 'vine-boom.mp3' },
  { name: 'Sad Violin', file: 'meme-violin-sad-violin.mp3' },
  { name: 'Bonk Meme', file: 'bonk-meme.mp3' },
  { name: 'Skibidi Toilet', file: 'skibidi-toilet.mp3' },
  { name: 'DAMN!', file: 'friday-damn.mp3' },
  { name: 'Fart', file: 'dry-fart.mp3' },
].map((s, i) => ({
  id: `bundled-${i + 1}`,
  name: s.name,
  url: `${config.myinstants}/media/sounds/${s.file}`,
  category: 'meme',
  imageUrl: `${config.myinstants}/favicon.ico`,
}));

function parseInstantsHtml(html, category) {
  const $ = cheerio.load(html);
  const seen = new Set();
  const out = [];
  const add = (audioPath, name, imgSrc) => {
    if (!audioPath || !/\.mp3(\?|$)/i.test(audioPath)) return;
    const cleanPath = audioPath.split(/[?#]/)[0];
    if (seen.has(cleanPath)) return;
    seen.add(cleanPath);
    let label = String(name || '').replace(/\s+/g, ' ').trim();
    if (!label) label = path.basename(cleanPath, '.mp3').replace(/[-_]+/g, ' ').trim() || 'Sound';
    out.push({
      id: cleanPath,
      name: label,
      url: new URL(cleanPath, config.myinstants).toString(),
      category: category || 'trending',
      imageUrl: imgSrc ? new URL(imgSrc, config.myinstants).toString() : `${config.myinstants}/favicon.ico`,
    });
  };

  // Primary: the current `<div class="instant">` result cards.
  $('div.instant').each((_, el) => {
    const node = $(el);
    const button = node.find('button.small-button').first();
    const onclick = button.attr('onclick') || '';
    const match = onclick.match(/play\(\s*['"]([^'"]+\.mp3)['"]/i) ||
      (button.attr('data-url') || '').match(/(.+)\.mp3/i);
    if (!match) return;
    const name = node.find('a.instant-link').first().text() ||
      (button.attr('title') || '').replace(/^Play\s+/i, '').replace(/\s+sound$/i, '');
    const img = node.find('img.instant-image, img.instant-thumbnail, img.instant-image-container img').first().attr('src');
    add(match[1], name, img);
  });

  // Secondary: any playable MP3 referenced elsewhere if the cards changed.
  if (out.length === 0) {
    $('[onclick]').each((_, el) => {
      const m = ($(el).attr('onclick') || '').match(/play\(\s*['"]([^'"]+\.mp3)['"]/i);
      if (m) add(m[1], $(el).attr('title') || '', null);
    });
    if (out.length === 0) {
      $('a[href$=".mp3"], source[src$=".mp3"]').each((_, el) => {
        add($(el).attr('href') || $(el).attr('src'), $(el).text() || $(el).attr('title') || '', null);
      });
    }
  }
  return out;
}

async function fetchVercelSounds(query) {
  const raw = String(process.env.VERCEL_SOUNDS_URL || '').trim();
  if (!raw) return [];
  const headers = { 'User-Agent': config.userAgent };
  if (process.env.VERCEL_BYPASS_TOKEN) {
    headers['x-vercel-protection-bypass'] = process.env.VERCEL_BYPASS_TOKEN;
  }
  const response = await fetch(raw, {
    headers,
    signal: AbortSignal.timeout(9000),
    redirect: 'follow',
  });
  if (!response.ok) throw new Error(`Vercel HTTP ${response.status}`);
  const text = await response.text();
  const base = new URL(raw).origin;
  const found = new Map();
  const pattern = /https?:\/\/[^"\s'<>]+?\.(?:mp3|wav|ogg|m4a)(?:\?"[^"\s'<>]*)?/gi;
  for (const match of text.match(pattern) || []) {
    let url = match.replace(/&amp;/g, '&');
    try { url = new URL(url, base).toString(); } catch (_) { continue; }
    const name = decodeURIComponent(url.split('/').pop() || 'sound')
      .replace(/\.[a-z0-9]+$/i, '')
      .replace(/[-_]+/g, ' ')
      .trim();
    if (!query || name.toLowerCase().includes(query.toLowerCase())) {
      found.set(url, { name, url, source: 'vercel' });
    }
  }
  return [...found.values()];
}

module.exports = { bundledSounds, parseInstantsHtml, fetchVercelSounds };