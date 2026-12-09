const fs = require('fs');
const nodemailer = require('nodemailer');

const config = require('../config');

function appendOutbox({ to, subject, body }) {
  const entry = {
    timestamp: new Date().toISOString(),
    to,
    subject,
    body,
  };
  fs.appendFileSync(config.outboxLog, JSON.stringify(entry) + '\n', 'utf8');
}

/** Send via SMTP when configured; otherwise append to outbox.log and return demo:true. */
async function sendEmail({ to, subject, body }) {
  const { SMTP_HOST, SMTP_USER, SMTP_PASS } = process.env;

  if (!SMTP_HOST || !SMTP_USER || !SMTP_PASS) {
    appendOutbox({ to, subject, body });
    return {
      demo: true,
      note: 'SMTP not configured - message saved to outbox.log',
    };
  }

  const port = parseInt(process.env.SMTP_PORT || '587', 10);
  const transporter = nodemailer.createTransport({
    host: SMTP_HOST,
    port: Number.isFinite(port) ? port : 587,
    secure: port === 465,
    auth: { user: SMTP_USER, pass: SMTP_PASS },
  });

  await transporter.sendMail({
    from: process.env.SMTP_FROM || SMTP_USER,
    to,
    subject,
    text: body,
  });

  return { success: true };
}

module.exports = { sendEmail };