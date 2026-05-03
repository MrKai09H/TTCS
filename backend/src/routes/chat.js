const express = require('express');
const router = express.Router();
const firebaseService = require('../services/firebaseService');
const openAiService = require('../services/openAiService');
const { getChatSystemPrompt, getChatUserPrompt } = require('../prompts/chatPrompts');

// POST /api/chat
router.post('/chat', async (req, res) => {
  try {
    const { deviceId, zoneId, message } = req.body;

    if (!deviceId || !zoneId || !message) {
      return res.status(400).json({ error: 'deviceId, zoneId, and message are required' });
    }

    // Get context
    const latestTelemetry = await firebaseService.getLatestTelemetry(deviceId, zoneId);
    const recentAnalysis = await firebaseService.getLatestAnalysis(deviceId, zoneId);
    const recentChat = await firebaseService.getRecentChatHistory(deviceId, zoneId, 5);
    const currentThresholds = await firebaseService.getCurrentThresholds();

    const context = {
      latestTelemetry,
      recentAnalysis,
      recentChat,
      currentThresholds
    };

    // Get prompts
    const systemPrompt = getChatSystemPrompt();
    const userPrompt = getChatUserPrompt(message, context);

    // Call OpenAI
    const reply = await openAiService.chatWithAssistant(systemPrompt, userPrompt);

    // Save chat history
    await firebaseService.saveChatHistory(deviceId, zoneId, {
      userMessage: message,
      assistantReply: reply
    });

    res.json({
      success: true,
      reply: reply
    });

  } catch (error) {
    console.error('Chat route error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/apply-thresholds
router.post('/apply-thresholds', async (req, res) => {
  try {
    const { thresholds } = req.body;

    if (!thresholds || typeof thresholds !== 'object') {
      return res.status(400).json({ error: 'thresholds object is required' });
    }

    // Validate threshold keys
    const validKeys = ['tHigh', 'tLow', 'sDry', 'sWet', 'lDark', 'lBright', 'cHigh', 'cLow'];
    const filtered = {};
    for (const [key, value] of Object.entries(thresholds)) {
      if (validKeys.includes(key) && typeof value === 'number') {
        filtered[key] = value;
      }
    }

    if (Object.keys(filtered).length === 0) {
      return res.status(400).json({ error: 'No valid threshold values provided' });
    }

    await firebaseService.updateThresholds(filtered);

    res.json({
      success: true,
      applied: filtered,
      message: 'Đã cập nhật ngưỡng thành công'
    });

  } catch (error) {
    console.error('Apply thresholds error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;