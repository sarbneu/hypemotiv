const { execFile } = require('child_process');
const fs = require('fs');
const path = require('path');
const os = require('os');
const crypto = require('crypto');
const { promisify } = require('util');

const config = require('../config');
const { detectMime } = require('./mime');

const execFileAsync = promisify(execFile);

function ytdlpPath() {
  return config.ytdlpBin;
}

function ffmpegPath() {
  return config.ffmpegBin;
}

/** Remove every temp artifact created for a rip/extract job. */
function cleanupTempFiles(base) {
  const dir = path.dirname(base);
  const prefix = path.basename(base);
  try {
    for (const name of fs.readdirSync(dir)) {
      if (!name.startsWith(prefix)) continue;
      try { fs.unlinkSync(path.join(dir, name)); } catch (_) { /* ignore */ }
    }
  } catch (_) { /* ignore */ }
}

/** Locate a non-empty yt-dlp output file sharing the given temp base name. */
function findTempOutput(base, wantedExt) {
  const dir = path.dirname(base);
  const prefix = path.basename(base);
  try {
    const names = fs.readdirSync(dir)
      .filter((n) => n.startsWith(prefix + '.') &&
        (!wantedExt || n.toLowerCase().endsWith(wantedExt)))
      .sort();
    for (const name of names) {
      const full = path.join(dir, name);
      if (fs.existsSync(full) && fs.statSync(full).size > 0) return full;
    }
  } catch (_) { /* ignore */ }
  return null;
}

async function ytdlpAvailable() {
  try {
    await execFileAsync(ytdlpPath(), ['--version'], { timeout: 8000 });
    return true;
  } catch (_) {
    return false;
  }
}

async function ripWithYtdlp(url) {
  if (!(await ytdlpAvailable())) {
    const error = new Error('Install yt-dlp: brew install yt-dlp');
    error.status = 503;
    throw error;
  }
  const tmpBase = path.join(os.tmpdir(), `hypemotiv-rip-${crypto.randomUUID()}`);
  try {
    await execFileAsync(
      ytdlpPath(),
      ['-f', 'bestaudio/best', '--no-playlist', '-o', tmpBase, url],
      { timeout: 180000, maxBuffer: 8 * 1024 * 1024 }
    );
    let produced = tmpBase;
    if (!fs.existsSync(produced)) {
      const candidate = fs.readdirSync(os.tmpdir())
        .find((n) => n.startsWith(path.basename(tmpBase) + '.'));
      if (candidate) produced = path.join(os.tmpdir(), candidate);
    }
    if (!fs.existsSync(produced)) throw new Error('yt-dlp produced no output file');
    const buffer = fs.readFileSync(produced);
    if (buffer.length > config.maxUploadMb * 1024 * 1024) {
      throw new Error(`File too large (max ${config.maxUploadMb}MB)`);
    }
    return { buffer, mimeType: detectMime(produced, null), fileName: path.basename(produced) };
  } finally {
    cleanupTempFiles(tmpBase);
  }
}

module.exports = {
  ytdlpPath,
  ffmpegPath,
  cleanupTempFiles,
  findTempOutput,
  ytdlpAvailable,
  ripWithYtdlp,
};