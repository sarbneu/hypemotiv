const express = require('express');

const { jsonError } = require('../middleware/error');
const { sendEmail } = require('../services/email');

const router = express.Router();

// ---------------------------------------------------------------------------
// Email delivery (nodemailer SMTP, outbox.log demo fallback)
// ---------------------------------------------------------------------------
router.post('/email/send', async (req, res) => {
  try {
    const { to, subject, body } = req.body || {};
    if (typeof to !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(to.trim())) {
      return jsonError(res, 400, 'A valid "to" email address is required');
    }
    if (typeof subject !== 'string' || !subject.trim()) {
      return jsonError(res, 400, '"subject" is required');
    }
    if (typeof body !== 'string' || !body.trim()) {
      return jsonError(res, 400, '"body" is required');
    }

    const result = await sendEmail({ to: to.trim(), subject, body });
    if (result.demo) {
      return res.json({ success: true, demo: true, note: result.note });
    }
    return res.json({ success: true });
  } catch (err) {
    console.error('[email] send error:', err);
    return jsonError(res, 502, 'Failed to send email', { details: err.message });
  }
});

module.exports = router;