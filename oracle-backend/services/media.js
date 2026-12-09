const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const { execFile } = require('child_process');
const { promisify } = require('util');

const config = require('../config');
const {
  mediaExtRe,
  videoHostRe,
  extractMediaUrlFromHtml,
  downloadDirect,
} = require('../utils/media');
const {
  ripWithYtdlp,
  cleanupTempFiles,
  findTempOutput,
  ytdlpPath,
  ffmpegPath,
} = require('../utils/ytdlp');
const { storeFile } = require('./files');

const execFileAsync = promisify(execFile);

/**
 * Download media from a direct URL, a video page via yt-dlp, or a page that
 * references an audio URL. Returns the stored file record.
 */
async function ripUrl(rawUrl, userId, baseUrl) {
  const target = String(rawUrl).trim();
  if (!/^https?:\/\//i.test(target)) {
    const error = new Error('A valid http(s) url is required');
    error.status = 400;
    throw error;
  }

  let ripped;

  if (mediaExtRe.test(new URL(target).pathname)) {
    ripped = await downloadDirect(target);
  } else if (videoHostRe.test(target)) {
    ripped = await ripWithYtdlp(target);
  } else {
    // Non-media page URL: scrape for an EXPLICIT audio URL and download that
    // exact URL. Never fall back to bundled/unrelated meme sounds.
    let mediaUrl = null;
    try {
      const page = await fetch(target, {
        headers: { 'User-Agent': config.userAgent, 'Accept-Language': 'en-US,en;q=0.9' },
        signal: AbortSignal.timeout(15000),
        redirect: 'follow',
      });
      if (!page.ok) throw new Error(`page HTTP ${page.status}`);
      mediaUrl = extractMediaUrlFromHtml(await page.text(), target);
    } catch (pageErr) {
      console.warn('[rip] page scrape failed:', pageErr.message);
    }
    if (!mediaUrl) {
      const error = new Error('No downloadable audio URL found on the page');
      error.status = 422;
      error.details = 'Expected og:audio, twitter:player:stream, an <audio>/<source> src, or JSON-LD contentUrl. No bundled fallback is used.';
      throw error;
    }
    ripped = await downloadDirect(mediaUrl);
    try {
      ripped.fileName = decodeURIComponent(path.basename(new URL(mediaUrl).pathname)) || undefined;
    } catch (_) { /* keep generated name */ }
  }

  let fileName = ripped.fileName;
  if (!fileName) {
    const fromUrl = path.basename(new URL(target).pathname) || 'ripped.mp3';
    fileName = decodeURIComponent(fromUrl).slice(0, 240);
  }

  return storeFile(
    ripped.buffer,
    fileName,
    ripped.mimeType,
    'audio',
    String(userId || 'demo').slice(0, 100),
    baseUrl
  );
}

/** Extract audio from an uploaded video using yt-dlp, falling back to ffmpeg. */
async function extractAudioToMp3(buffer, originalName, userId, baseUrl) {
  const tmpBase = path.join(os.tmpdir(), `hypemotiv-extract-${crypto.randomUUID()}`);
  const srcExt = (path.extname(originalName).toLowerCase().match(/^\.[a-z0-9]+$/) || ['.mp4'])[0];
  const inputPath = `${tmpBase}${srcExt}`;
  const outputPath = `${tmpBase}.mp3`;
  let produced = null;
  let lastError = null;

  try {
    fs.writeFileSync(inputPath, buffer);

    // 1) yt-dlp extracts the audio track directly to MP3 (never a playlist).
    try {
      await execFileAsync(ytdlpPath(), [
        '--extract-audio', '--audio-format', 'mp3', '--no-playlist',
        '-o', `${tmpBase}.%(ext)s`, inputPath,
      ], { timeout: 180000, maxBuffer: 8 * 1024 * 1024 });
      produced = fs.existsSync(outputPath) && fs.statSync(outputPath).size > 0
        ? outputPath : findTempOutput(tmpBase, '.mp3');
    } catch (err) {
      lastError = err;
      console.warn('[extract-audio] yt-dlp failed, trying ffmpeg:', err.message);
    }

    // 2) ffmpeg fallback — only when yt-dlp failed or produced nothing.
    if (!produced) {
      try {
        await execFileAsync(ffmpegPath(), [
          '-y', '-i', inputPath, '-vn', '-acodec', 'libmp3lame', outputPath,
        ], { timeout: 180000, maxBuffer: 8 * 1024 * 1024 });
        produced = fs.existsSync(outputPath) && fs.statSync(outputPath).size > 0
          ? outputPath : findTempOutput(tmpBase, '.mp3');
      } catch (err) {
        lastError = err;
      }
    }

    if (!produced) {
      throw new Error(`Could not extract audio${lastError ? `: ${lastError.message}` : ''}`);
    }

    const extracted = fs.readFileSync(produced);
    if (extracted.length > config.maxUploadMb * 1024 * 1024) {
      const error = new Error(`Extracted audio too large (max ${config.maxUploadMb}MB)`);
      error.status = 413;
      throw error;
    }

    const baseName = originalName.replace(/\.[^.]+$/, '').slice(0, 240) || 'audio';
    return await storeFile(
      extracted,
      `${baseName}.mp3`,
      'audio/mpeg',
      'audio',
      String(userId || 'demo').slice(0, 100),
      baseUrl
    );
  } finally {
    cleanupTempFiles(tmpBase);
  }
}

module.exports = { ripUrl, extractAudioToMp3 };