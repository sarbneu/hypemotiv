const express = require('express');

const { getDbConnection } = require('../db/oracle');

const router = express.Router();

// Get all alarms for a user
router.get('/alarms', async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId) {
      return res.status(400).json({ error: 'userId query parameter is required' });
    }

    const connection = await getDbConnection();

    const result = await connection.execute(
      `SELECT alarm_id, title, scheduled_time, audio_url, enabled, created_at
       FROM hypemotiv.alarm_settings
       WHERE user_id = :userId
       ORDER BY scheduled_time`,
      [userId]
    );

    await connection.close();
    res.json({ success: true, alarms: result.rows || [] });
  } catch (err) {
    console.error('Error fetching alarms:', err);
    res.status(500).json({ error: 'Failed to fetch alarms', details: err.message });
  }
});

// Save alarms for a user
router.post('/alarms', async (req, res) => {
  try {
    const { userId, alarms } = req.body;
    if (!userId || !Array.isArray(alarms)) {
      return res.status(400).json({ error: 'userId and alarms array are required' });
    }

    const connection = await getDbConnection();

    await connection.execute('DELETE FROM hypemotiv.alarm_settings WHERE user_id = :userId', [userId]);

    for (const alarm of alarms) {
      await connection.execute(
        `INSERT INTO hypemotiv.alarm_settings (alarm_id, user_id, title, scheduled_time, audio_url, enabled, created_at)
         VALUES (:alarmId, :userId, :title, TO_TIMESTAMP(:scheduledTime, 'YYYY-MM-DD"T"HH24:MI:SS'), :audioUrl, :enabled, SYSTIMESTAMP)`,
        {
          alarmId: alarm.id,
          userId,
          title: alarm.title,
          scheduledTime: alarm.scheduledTime,
          audioUrl: alarm.audioUrl,
          enabled: alarm.enabled,
        }
      );
    }

    await connection.commit();
    await connection.close();
    res.json({ success: true, message: 'Alarms saved successfully' });
  } catch (err) {
    console.error('Error saving alarms:', err);
    res.status(500).json({ error: 'Failed to save alarms', details: err.message });
  }
});

module.exports = router;