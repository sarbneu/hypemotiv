const oracledb = require('oracledb');

const config = require('../config');

// node-oracledb returns BLOB columns as Buffers (needed for streaming).
oracledb.fetchLobsAsBuffers = true;

let pool = null;
let poolInitPromise = null;

function dbConfig() {
  return {
    user: process.env.ORACLE_USER,
    password: process.env.ORACLE_PASSWORD,
    connectString: process.env.ORACLE_CONNECTSTRING,
  };
}

function isOracleConfigured() {
  return Boolean(process.env.ORACLE_CONNECTSTRING && process.env.ORACLE_USER);
}

async function initPool() {
  if (!isOracleConfigured()) return null;
  if (pool) return pool;
  if (!poolInitPromise) {
    poolInitPromise = (async () => {
      let lastError;
      for (let attempt = 1; attempt <= 3; attempt += 1) {
        try {
          const created = await oracledb.createPool({
            ...dbConfig(),
            poolMin: config.pool.min,
            poolMax: config.pool.max,
            poolIncrement: config.pool.increment,
            poolTimeout: 60,
            connectTimeout: 10,
          });
          console.log(`[oracle] connection pool ready (min=${config.pool.min} max=${config.pool.max})`);
          return created;
        } catch (err) {
          lastError = err;
          if (attempt < 3) await new Promise((resolve) => setTimeout(resolve, 400 * attempt));
        }
      }
      console.warn('[oracle] pool unavailable, falling back to direct connections:', lastError && lastError.message);
      return null;
    })().then((created) => {
      pool = created;
      return pool;
    });
  }
  return poolInitPromise;
}

async function getDbConnection() {
  if (!isOracleConfigured()) {
    throw new Error('Oracle is not configured (ORACLE_CONNECTSTRING / ORACLE_USER missing)');
  }
  const activePool = await initPool();
  if (activePool) {
    try {
      return await activePool.getConnection();
    } catch (err) {
      console.warn('[oracle] pool.getConnection failed, using direct connection:', err.message);
    }
  }
  return oracledb.getConnection(dbConfig());
}

async function closePool() {
  if (!pool) return;
  try {
    await pool.close(10);
    console.log('[oracle] connection pool closed');
  } catch (err) {
    console.warn('[oracle] pool close failed:', err.message);
  } finally {
    pool = null;
  }
}

// Cached, non-fatal Oracle status for /api/health.
const healthCache = { at: 0, oracle: 'unavailable', files: 'local' };

async function oracleHealth() {
  if (Date.now() - healthCache.at < 10000) {
    return { oracle: healthCache.oracle, filesBackend: healthCache.files };
  }

  let oracle = 'unavailable';
  let filesBackend = 'local';

  try {
    const connection = await getDbConnection();
    try {
      await connection.execute('SELECT 1 FROM DUAL');
      oracle = 'connected';
      const tables = await connection.execute(
        `SELECT COUNT(*) FROM user_tables WHERE table_name = 'APP_FILES'`
      );
      filesBackend = tables.rows && tables.rows[0][0] > 0 ? 'oracle' : 'local';
    } finally {
      await connection.close();
    }
  } catch (_) {
    // Never fail the health endpoint when the DB is down.
  }

  healthCache.at = Date.now();
  healthCache.oracle = oracle;
  healthCache.files = filesBackend;
  return { oracle, filesBackend };
}

module.exports = {
  isOracleConfigured,
  initPool,
  getDbConnection,
  closePool,
  oracleHealth,
};