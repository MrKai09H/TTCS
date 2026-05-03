const express = require('express');
const router = express.Router();
const analyzeService = require('../services/analyzeService');
const notificationService = require('../services/notificationService');

// POST /api/analyze
router.post('/analyze', async (req, res) => {
  try {
    const { deviceId, zoneId } = req.body;

    if (!deviceId || !zoneId) {
      return res.status(400).json({ error: 'deviceId and zoneId are required' });
    }

    // Perform analysis
    const result = await analyzeService.analyzeGreenhouse(deviceId, zoneId);

    // Create notification if needed
    const notification = await notificationService.createNotificationIfNeeded(deviceId, zoneId, result);

    res.json({
      success: true,
      data: result,
      notification: notification
    });

  } catch (error) {
    console.error('Analyze route error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;