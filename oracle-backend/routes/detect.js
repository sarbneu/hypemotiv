const express = require('express');
const path = require('path');

const config = require('../config');
const { upload } = require('../middleware/upload');
const { jsonError } = require('../middleware/error');

const router = express.Router();

// ---------------------------------------------------------------------------
// Roboflow toothbrush detection (optional; app falls back when disabled)
// ---------------------------------------------------------------------------
router.post('/detect/toothbrush', (req, res) => {
  const apiKey = String(process.env.ROBOFLOW_API_KEY || '').trim();
  const modelId = String(process.env.ROBOFLOW_MODEL_ID || '').trim();
  if (!apiKey || !modelId) {
    // HTTP 200 + configured:false lets the app use its local fallback.
    return res.json({ success: false, configured: false, detections: [] });
  }

  upload.single('file')(req, res, async (multerErr) => {
    if (multerErr) {
      if (multerErr.code === 'LIMIT_FILE_SIZE') {
        return jsonError(res, 413, `File too large (max ${config.maxUploadMb}MB)`);
      }
      return jsonError(res, 400, 'Upload failed', { details: multerErr.message });
    }
    if (!req.file) return jsonError(res, 400, "multipart field 'file' is required");

    const imageMime = String(req.file.mimetype || '').toLowerCase();
    const originalName = path.basename(String(req.file.originalname || 'image.jpg'));
    if (!imageMime.startsWith('image/') && !/\.(jpe?g|png|webp|bmp|gif)$/i.test(originalName)) {
      return jsonError(res, 415, "multipart field 'file' must be an image/* file");
    }

    const version = String(process.env.ROBOFLOW_VERSION || '1').trim() || '1';
    try {
      // Node 18+ ships fetch / FormData / Blob — no extra dependency needed.
      const form = new FormData();
      form.append('file', new Blob([req.file.buffer], {
        type: imageMime.startsWith('image/') ? imageMime : 'image/jpeg',
      }), originalName || 'image.jpg');
      const endpoint = `https://detect.roboflow.com/${encodeURIComponent(modelId)}/${encodeURIComponent(version)}?api_key=${encodeURIComponent(apiKey)}`;
      const upstream = await fetch(endpoint, {
        method: 'POST',
        body: form,
        signal: AbortSignal.timeout(30000),
      });
      if (!upstream.ok) {
        const detail = (await upstream.text().catch(() => '')).slice(0, 300);
        console.warn('[detect] Roboflow HTTP', upstream.status, detail);
        return jsonError(res, 502, 'Roboflow inference failed', { details: `HTTP ${upstream.status}` });
      }
      let payload;
      try { payload = await upstream.json(); }
      catch (_) { return jsonError(res, 502, 'Roboflow returned invalid JSON'); }
      const predictions = payload && Array.isArray(payload.predictions) ? payload.predictions : [];
      const detections = predictions.map((p) => ({
        class: String(p.class ?? p.className ?? p.label ?? ''),
        confidence: Number(p.confidence ?? 0),
        x: Number(p.x ?? 0),
        y: Number(p.y ?? 0),
        width: Number(p.width ?? 0),
        height: Number(p.height ?? 0),
      })).filter((d) => d.class);
      return res.json({ success: true, detections });
    } catch (err) {
      console.error('[detect] Roboflow error:', err.message);
      return jsonError(res, 502, 'Roboflow inference unavailable', { details: err.message });
    }
  });
});

module.exports = router;