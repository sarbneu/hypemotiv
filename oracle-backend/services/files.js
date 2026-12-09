const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const oracledb = require('oracledb');

const config = require('../config');
const { getDbConnection } = require('../db/oracle');

const metaPath = (fileId) => path.join(config.uploadDir, `${fileId}.json`);
const bytesPath = (fileId) => path.join(config.uploadDir, fileId);

function safeFileId(value) {
  return typeof value === 'string' && config.fileIdPattern.test(value) ? value : null;
}

/**
 * Store bytes in Oracle BLOB (primary). If the DB is unreachable or the table
 * is missing, write to uploads/ + a sidecar JSON so the demo still works.
 */
async function storeFile(buffer, fileName, mimeType, kind, userId, baseUrl) {
  const fileId = crypto.randomUUID();
  const cleanName = path.basename(String(fileName || 'upload.bin')).slice(0, 240) || 'upload.bin';
  const cleanKind = ['audio', 'video', 'image', 'document', 'other'].includes(kind) ? kind : 'other';
  const cleanUser = String(userId || 'demo').slice(0, 100);
  let storage = 'local';

  try {
    const connection = await getDbConnection();
    try {
      await connection.execute(
        `INSERT INTO hypemotiv.app_files
           (file_id, user_id, file_name, mime_type, file_size, kind, data, created_at)
         VALUES (:id, :userId, :name, :mime, :fileSize, :kind, :fileData, SYSTIMESTAMP)`,
        {
          id: fileId,
          userId: cleanUser,
          name: cleanName,
          mime: mimeType,
          fileSize: buffer.length,
          kind: cleanKind,
          fileData: { dir: oracledb.BIND_IN, type: oracledb.BLOB, val: buffer },
        },
        { autoCommit: true }
      );
      storage = 'oracle';
    } finally {
      await connection.close();
    }
  } catch (err) {
    console.warn('[files] Oracle unavailable, using local disk fallback:', err.message);
    fs.writeFileSync(bytesPath(fileId), buffer);
    fs.writeFileSync(metaPath(fileId), JSON.stringify({
      fileId,
      userId: cleanUser,
      fileName: cleanName,
      mimeType,
      fileSize: buffer.length,
      kind: cleanKind,
      storage: 'local',
      createdAt: new Date().toISOString(),
    }));
  }

  return {
    fileId,
    url: `${baseUrl}/api/files/${fileId}`,
    fileName: cleanName,
    mimeType,
    fileSize: buffer.length,
    kind: cleanKind,
    storage,
  };
}

/** Read stored bytes + metadata from Oracle, then from the local fallback. */
async function readFile(fileId) {
  try {
    const connection = await getDbConnection();
    try {
      const meta = await connection.execute(
        `SELECT file_name, mime_type, DBMS_LOB.GETLENGTH(data) AS length
         FROM hypemotiv.app_files WHERE file_id = :id`,
        [fileId]
      );
      if (!meta.rows || meta.rows.length === 0) return null;

      const [fileName, mimeType, length] = meta.rows[0];
      const total = Number(length);
      const chunks = [];
      const chunkSize = 1024 * 1024;
      let offset = 1;

      // Read the LOB in chunks; this driver version returns zero-filled Buffers
      // for direct BLOB fetches, so use DBMS_LOB.SUBSTR instead.
      while (offset <= total) {
        const amount = Math.min(chunkSize, total - offset + 1);
        const chunk = await connection.execute(
          `SELECT DBMS_LOB.SUBSTR(data, :len, :off) AS chunk
           FROM hypemotiv.app_files WHERE file_id = :id`,
          [amount, offset, fileId]
        );
        const value = chunk.rows && chunk.rows[0] && chunk.rows[0][0];
        if (value) chunks.push(Buffer.from(value));
        offset += amount;
      }

      return {
        buffer: Buffer.concat(chunks),
        mimeType: mimeType || 'application/octet-stream',
        fileName: fileName || fileId,
        storage: 'oracle',
      };
    } finally {
      await connection.close();
    }
  } catch (err) {
    console.warn('[files] Oracle read failed, trying local fallback:', err.message);
  }

  const metaFile = metaPath(fileId);
  const blobFile = bytesPath(fileId);
  if (fs.existsSync(metaFile) && fs.existsSync(blobFile)) {
    const meta = JSON.parse(fs.readFileSync(metaFile, 'utf8'));
    return {
      buffer: fs.readFileSync(blobFile),
      mimeType: meta.mimeType || 'application/octet-stream',
      fileName: meta.fileName || fileId,
      storage: 'local',
    };
  }
  return null;
}

/** List metadata from Oracle when possible, otherwise from local sidecars. */
async function listFiles(userId) {
  const rows = [];
  try {
    const connection = await getDbConnection();
    try {
      const sql = userId
        ? `SELECT file_id, user_id, file_name, mime_type, file_size, kind, created_at
           FROM hypemotiv.app_files WHERE user_id = :userId ORDER BY created_at DESC`
        : `SELECT file_id, user_id, file_name, mime_type, file_size, kind, created_at
           FROM hypemotiv.app_files ORDER BY created_at DESC`;
      const result = await connection.execute(sql, userId ? [userId] : []);
      for (const r of result.rows || []) {
        rows.push({
          fileId: r[0], userId: r[1], fileName: r[2], mimeType: r[3],
          fileSize: r[4], kind: r[5], createdAt: r[6], storage: 'oracle',
        });
      }
    } finally {
      await connection.close();
    }
    return rows;
  } catch (err) {
    console.warn('[files] Oracle list failed, listing local fallback:', err.message);
  }

  for (const name of fs.readdirSync(config.uploadDir)) {
    if (!name.endsWith('.json')) continue;
    try {
      const meta = JSON.parse(fs.readFileSync(path.join(config.uploadDir, name), 'utf8'));
      if (!userId || meta.userId === userId) rows.push(meta);
    } catch (_) { /* ignore corrupt sidecar */ }
  }
  return rows.sort((a, b) => String(b.createdAt || '').localeCompare(String(a.createdAt || '')));
}

module.exports = {
  metaPath,
  bytesPath,
  safeFileId,
  storeFile,
  readFile,
  listFiles,
};