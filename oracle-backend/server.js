const express = require('express');
const cors = require('cors');
const fs = require('fs');

const config = require('./config');
const { initPool, closePool } = require('./db/oracle');
const { errorHandler } = require('./middleware/error');

const healthRoutes = require('./routes/health');
const alarmRoutes = require('./routes/alarms');
const checklistRoutes = require('./routes/checklists');
const streakRoutes = require('./routes/streaks');
const quoteRoutes = require('./routes/quotes');
const soundRoutes = require('./routes/sounds');
const fileRoutes = require('./routes/files');
const mediaRoutes = require('./routes/media');
const detectRoutes = require('./routes/detect');
const emailRoutes = require('./routes/email');

const app = express();

// Middleware — required so Express sees the external HTTPS scheme on the VPS.
app.set('trust proxy', 1);
app.use(cors());
app.use(express.json({ limit: '1mb' }));

// Ensure runtime directories exist.
fs.mkdirSync(config.uploadDir, { recursive: true });

app.use('/api', healthRoutes);
app.use('/api', alarmRoutes);
app.use('/api', checklistRoutes);
app.use('/api', streakRoutes);
app.use('/api', quoteRoutes);
app.use('/api', soundRoutes);
app.use('/api', fileRoutes);
app.use('/api', mediaRoutes);
app.use('/api', detectRoutes);
app.use('/api', emailRoutes);

// Consistent JSON error handler (covers malformed JSON, etc.)
app.use(errorHandler);

// Start the server — 0.0.0.0 so it is reachable from nginx / the VPS network.
const server = app.listen(config.port, '0.0.0.0', () => {
  console.log(`HypeMotiv Oracle Backend running on 0.0.0.0:${config.port}`);
  console.log(`Oracle connectString: ${process.env.ORACLE_CONNECTSTRING || '(not configured)'}`);
  // Create the connection pool at startup (with retry). Failure is non-fatal:
  // all helpers fall back to direct connections / local storage.
  initPool().catch(() => {});
});

let shuttingDown = false;
async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  console.log(`Received ${signal}, shutting down...`);
  await closePool();
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 3000).unref();
}
process.on('SIGINT', () => { shutdown('SIGINT'); });
process.on('SIGTERM', () => { shutdown('SIGTERM'); });

module.exports = app;