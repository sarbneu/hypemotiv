const express = require('express');

const { oracleHealth } = require('../db/oracle');

const router = express.Router();

router.get('/health', async (req, res) => {
  const db = await oracleHealth();
  res.json({
    status: 'ok',
    app: 'HypeMotiv Oracle Backend',
    oracle: db.oracle,
    filesBackend: db.filesBackend,
    timestamp: new Date().toISOString(),
  });
});

module.exports = router;