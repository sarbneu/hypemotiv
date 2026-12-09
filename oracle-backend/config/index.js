require('dotenv').config();

const path = require('path');
const fs = require('fs');

const intFromEnv = (key, fallback, min = 1) => {
  const parsed = parseInt(process.env[key] || String(fallback), 10);
  if (!Number.isFinite(parsed)) return fallback;
  return parsed < min ? min : parsed;
};

const port = intFromEnv('PORT', 3000);
const maxUploadMb = intFromEnv('MAX_UPLOAD_MB', 25);

const uploadDir = path.join(__dirname, '..', 'uploads');
const outboxLog = path.join(__dirname, '..', 'outbox.log');

const myinstants = 'https://www.myinstants.com';
const userAgent = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';

const fileIdPattern = /^[A-Za-z0-9_-]{1,128}$/;

const mimeByExt = {
  '.mp3': 'audio/mpeg', '.m4a': 'audio/mp4', '.aac': 'audio/aac',
  '.wav': 'audio/wav', '.ogg': 'audio/ogg', '.opus': 'audio/ogg',
  '.webm': 'video/webm', '.mp4': 'video/mp4', '.mov': 'video/quicktime',
  '.mka': 'audio/x-matroska', '.mkv': 'video/x-matroska', '.flac': 'audio/flac',
};

const audioProxyHosts = new Set([
  'www.myinstants.com',
  'myinstants.com',
  'localhost',
  '127.0.0.1',
]);

for (const host of String(process.env.AUDIO_PROXY_EXTRA_HOSTS || '').split(',')) {
  const clean = host.trim();
  if (clean) audioProxyHosts.add(clean);
}

if (process.env.VERCEL_SOUNDS_URL) {
  try {
    audioProxyHosts.add(new URL(process.env.VERCEL_SOUNDS_URL).hostname);
  } catch (_) { /* ignore malformed URL */ }
}

const audioProxyAllowAll = String(process.env.AUDIO_PROXY_ALLOW_ALL || '')
  .trim().toLowerCase() === 'true';

const pool = {
  min: Math.max(0, parseInt(process.env.ORACLE_POOL_MIN || '0', 10) || 0),
  max: Math.max(1, parseInt(process.env.ORACLE_POOL_MAX || '10', 10) || 10),
  increment: Math.max(1, parseInt(process.env.ORACLE_POOL_INCREMENT || '1', 10) || 1),
};

const defaultYtdlp = '/Users/sarbeshwor/Library/Python/3.13/bin/yt-dlp';
const defaultFfmpeg = '/Users/sarbeshwor/.hermes/tools/ffmpeg-9.0.1-darwin-arm64/ffmpeg';

function resolveBinary(envKey, defaultPath, fallbackCmd) {
  if (process.env[envKey] && fs.existsSync(process.env[envKey])) return process.env[envKey];
  if (fs.existsSync(defaultPath)) return defaultPath;
  return fallbackCmd;
}

module.exports = {
  port,
  uploadDir,
  outboxLog,
  maxUploadMb,
  myinstants,
  userAgent,
  fileIdPattern,
  mimeByExt,
  audioProxyHosts,
  audioProxyAllowAll,
  ytdlpBin: resolveBinary('YTDLP_PATH', defaultYtdlp, 'yt-dlp'),
  ffmpegBin: resolveBinary('FFMPEG_PATH', defaultFfmpeg, 'ffmpeg'),
  pool,
};