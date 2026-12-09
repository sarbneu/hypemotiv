const express = require('express');

const config = require('../config');
const { upload } = require('../middleware/upload');
const { jsonError } = require('../middleware/error');
const { detectMime } = require('../utils/mime');
const { publicBaseUrl } = require('../utils/urls');
const { safeFileId, storeFile, readFile, listFiles } = require('../services/files');

const router = express.Router();

// ---------------------------------------------------------------------------
// File storage (Oracle BLOB primary, local disk fallback)
// ---------------------------------------------------------------------------
router.post('/files/upload', (req, res) => {
  upload.single('file')(req, res, async (multerErr) => {
    if (multerErr) {
      if (multerErr.code === 'LIMIT_FILE_SIZE') {
        return jsonError(res, 413, `File too large (max ${config.maxUploadMb}MB)`);
      }
      return jsonError(res, 400, 'Upload failed', { details: multerErr.message });
    }
    try {
      if (!req.file) return jsonError(res, 400, "multipart field 'file' is required");
      const userId = String(req.body.userId || 'demo').slice(0, 100);
      const kind = String(req.body.kind || 'audio');
      const mimeType = detectMime(req.file.originalname, req.file.mimetype);
      const saved = await storeFile(
        req.file.buffer,
        req.file.originalname,
        mimeType,
        kind,
        userId,
        publicBaseUrl(req)
      );
      return res.status(201).json({
        success: true,
        fileId: saved.fileId,
        url: saved.url,
        fileName: saved.fileName,
        mimeType: saved.mimeType,
        fileSize: saved.fileSize,
        storage: saved.storage,
      });
    } catch (err) {
      console.error('[files] upload error:', err);
      return jsonError(res, 500, 'Failed to store file', { details: err.message });
    }
  });
});

router.get('/files', async (req, res) => {
  try {
    const userId = req.query.userId ? String(req.query.userId).slice(0, 100) : null;
    const files = await listFiles(userId);
    res.json({ success: true, files });
  } catch (err) {
    console.error('[files] list error:', err);
    jsonError(res, 500, 'Failed to list files', { details: err.message });
  }
});

router.get('/files/:id', async (req, res) => {
  const fileId = safeFileId(req.params.id);
  if (!fileId) return jsonError(res, 400, 'Invalid file id');

  try {
    const file = await readFile(fileId);
    if (!file) return jsonError(res, 404, 'File not found');
    res.set('Content-Type', file.mimeType);
    res.set('Content-Length', String(file.buffer.length));
    res.set('Accept-Ranges', 'bytes');
    res.set('Cache-Control', 'private, max-age=3600');
    res.set('X-Content-Type-Options', 'nosniff');
    return res.send(file.buffer);
  } catch (err) {
    console.error('[files] stream error:', err);
    return jsonError(res, 500, 'Failed to read file', { details: err.message });
  }
});

module.exports = router;