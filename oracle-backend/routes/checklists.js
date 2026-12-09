const express = require('express');

const { getDbConnection } = require('../db/oracle');

const router = express.Router();

// Get checklists for a user
router.get('/checklists', async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId) {
      return res.status(400).json({ error: 'userId query parameter is required' });
    }

    const connection = await getDbConnection();

    const result = await connection.execute(
      `SELECT task_id, task_name, emoji, completed, completed_at
       FROM hypemotiv.user_checklists
       WHERE user_id = :userId
       ORDER BY task_name`,
      [userId]
    );

    await connection.close();
    res.json({ success: true, checklists: result.rows || [] });
  } catch (err) {
    console.error('Error fetching checklists:', err);
    res.status(500).json({ error: 'Failed to fetch checklists', details: err.message });
  }
});

// Save checklists for a user
router.post('/checklists', async (req, res) => {
  try {
    const { userId, checklists } = req.body;
    if (!userId || !Array.isArray(checklists)) {
      return res.status(400).json({ error: 'userId and checklists array are required' });
    }

    const connection = await getDbConnection();

    await connection.execute('DELETE FROM hypemotiv.user_checklists WHERE user_id = :userId', [userId]);

    for (const item of checklists) {
      await connection.execute(
        `INSERT INTO hypemotiv.user_checklists (task_id, user_id, task_name, emoji, completed, completed_at)
         VALUES (:taskId, :userId, :taskName, :emoji, :completed, :completedAt)`,
        {
          taskId: item.id,
          userId,
          taskName: item.title,
          emoji: item.emoji,
          completed: item.completed,
          completedAt: item.completedAt || null,
        }
      );
    }

    await connection.commit();
    await connection.close();
    res.json({ success: true, message: 'Checklists saved successfully' });
  } catch (err) {
    console.error('Error saving checklists:', err);
    res.status(500).json({ error: 'Failed to save checklists', details: err.message });
  }
});

module.exports = router;