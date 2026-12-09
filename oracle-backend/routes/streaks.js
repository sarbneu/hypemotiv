const express = require('express');

const { getDbConnection } = require('../db/oracle');

const router = express.Router();

// Get streak for a user
router.get('/streaks', async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId) {
      return res.status(400).json({ error: 'userId query parameter is required' });
    }

    const connection = await getDbConnection();

    const result = await connection.execute(
      `SELECT current_streak, longest_streak, last_active
       FROM hypemotiv.user_streaks
       WHERE user_id = :userId`,
      [userId]
    );

    await connection.close();
    res.json({ success: true, streak: result.rows && result.rows.length > 0 ? result.rows[0] : null });
  } catch (err) {
    console.error('Error fetching streak:', err);
    res.status(500).json({ error: 'Failed to fetch streak', details: err.message });
  }
});

// Save/updates streak for a user
router.post('/streaks', async (req, res) => {
  try {
    const { userId, currentStreak, longestStreak, lastActive } = req.body;
    if (!userId) {
      return res.status(400).json({ error: 'userId is required' });
    }

    const connection = await getDbConnection();

    // Oracle uses MERGE INTO for upsert.
    // First, delete existing record if it exists
    await connection.execute(
      `DELETE FROM hypemotiv.user_streaks WHERE user_id = :userId`,
      [userId]
    );

    // Insert new record
    await connection.execute(
      `INSERT INTO hypemotiv.user_streaks (user_id, current_streak, longest_streak, last_active, created_at)
       VALUES (:userId, :currentStreak, :longestStreak, :lastActive, SYSTIMESTAMP)`,
      {
        userId,
        currentStreak,
        longestStreak,
        lastActive: lastActive ? new Date(lastActive) : null,
      }
    );

    await connection.commit();
    await connection.close();
    res.json({ success: true, message: 'Streak saved successfully' });
  } catch (err) {
    console.error('Error saving streak:', err);
    res.status(500).json({ error: 'Failed to save streak', details: err.message });
  }
});

module.exports = router;