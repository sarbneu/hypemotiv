const express = require('express');
const path = require('path');

const config = require('../config');
const { upload } = require('../middleware/upload');
const { jsonError } = require('../middleware/error');
const { publicBaseUrl } = require('../utils/urls');
const { ripUrl, extractAudioToMp3 } = require('../services/media');

const router = express.Router();

const VIDEO_EXT_FOR_EXTRACT = /\.(mp4|mov|webm|mkv|avi|m4v|flv|wmv|mpeg|mpg|3gp)$/i;

// ---------------------------------------------------------------------------
// Video / direct-media ripper
// ---------------------------------------------------------------------------
router.post('/rip', async (req, res) => {
  try {
    const { url, userId } = req.body || {};
    if (typeof url !== 'string' || !/^https?:\/\//i.test(url.trim())) {
      return jsonError(res, 400, 'A valid http(s) url is required');
    }

    const saved = await ripUrl(url, userId, publicBaseUrl(req));
    return res.status(201).json({
      success: true,
      fileId: saved.fileId,
      url: saved.url,
      filename: saved.fileName,
      storage: saved.storage,
    });
  } catch (err) {
    console.error('[rip] error:', err.message);
    if (err.status === 503) return jsonError(res, 503, err.message);
    if (err.status === 422) return jsonError(res, 422, err.message, { details: err.details });
    return jsonError(res, 502, 'Failed to rip media', { details: err.message });
  }
});

// ---------------------------------------------------------------------------
// Video -> MP3 extraction (yt-dlp first, ffmpeg only as fallback)
// ---------------------------------------------------------------------------
router.post('/extract-audio', (req, res) => {
  upload.single('file')(req, res, async (multerErr) => {
    if (multerErr) {
      if (multerErr.code === 'LIMIT_FILE_SIZE') {
        return jsonError(res, 413, `File too large (max ${config.maxUploadMb}MB)`);
      }
      return jsonError(res, 400, 'Upload failed', { details: multerErr.message });
    }
    if (!req.file) return jsonError(res, 400, "multipart field 'file' is required");

    const fileMime = String(req.file.mimetype || '').toLowerCase();
    const originalName = path.basename(String(req.file.originalname || 'video'));
    if (!fileMime.startsWith('video/') && !VIDEO_EXT_FOR_EXTRACT.test(originalName)) {
      return jsonError(res, 415, "multipart field 'file' must be a video/* file");
    }

    try {
      const saved = await extractAudioToMp3(
        req.file.buffer,
        originalName,
        req.body.userId,
        publicBaseUrl(req)
      );
      return res.status(201).json({
        success: true,
        fileId: saved.fileId,
        url: saved.url,
        filename: saved.fileName,
        storage: saved.storage,
      });
    } catch (err) {
      console.error('[extract-audio] error:', err.message);
      if (err.status === 413) return jsonError(res, 413, err.message);
      return jsonError(res, 502, 'Failed to extract audio', { details: err.message });
    }
  });
});

module.exports = router;