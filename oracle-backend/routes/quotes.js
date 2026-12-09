const express = require('express');

const { getDbConnection } = require('../db/oracle');
const { SAMPLE_QUOTES } = require('../data/quotes');

const router = express.Router();

// Get quotes for the quote scraper
router.get('/quotes', (req, res) => {
  const count = req.query.count ? parseInt(req.query.count) : 1;
  const shuffled = [...SAMPLE_QUOTES].sort(() => Math.random() - 0.5);
  res.json({ success: true, quotes: shuffled.slice(0, count) });
});

// Save quotes for the quote scraper
router.post('/quotes', async (req, res) => {
  try {
    const { userId, quotes } = req.body;
    if (!userId || !Array.isArray(quotes)) {
      return res.status(400).json({ error: 'userId and quotes array are required' });
    }

    const connection = await getDbConnection();

    await connection.execute('DELETE FROM hypemotiv.user_quotes WHERE user_id = :userId', [userId]);

    for (const quote of quotes) {
      await connection.execute(
        `INSERT INTO hypemotiv.user_quotes (quote_id, user_id, text, author, created_at)
         VALUES (:quoteId, :userId, :text, :author, SYSTIMESTAMP)`,
        {
          quoteId: quote.id,
          userId,
          text: quote.text,
          author: quote.author,
        }
      );
    }

    await connection.commit();
    await connection.close();
    res.json({ success: true, message: 'Quotes saved successfully' });
  } catch (err) {
    console.error('Error saving quotes:', err);
    res.status(500).json({ error: 'Failed to save quotes', details: err.message });
  }
});

module.exports = router;