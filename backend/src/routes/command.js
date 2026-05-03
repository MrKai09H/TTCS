const express = require('express');
const router = express.Router();
const admin = require('firebase-admin');

const db = admin.database();

// POST /api/command - Điều khiển thiết bị từ Flutter app
router.post('/command', async (req, res) => {
  try {
    const { deviceId, zoneId, type, action, source } = req.body;

    // Validate input
    const errors = [];
    if (!deviceId) errors.push('deviceId is required');
    if (!zoneId) errors.push('zoneId is required');
    if (!type) errors.push('type is required');
    if (!action) errors.push('action is required');

    const validTypes = ['fan', 'pump', 'light', 'autoMode'];
    if (type && !validTypes.includes(type)) {
      errors.push(`type must be one of: ${validTypes.join(', ')}`);
    }

    const validActions = ['on', 'off'];
    if (action && !validActions.includes(action)) {
      errors.push(`action must be one of: ${validActions.join(', ')}`);
    }

    if (errors.length > 0) {
      return res.status(400).json({ success: false, errors });
    }

    const value = action === 'on';

    // Ghi vào /controls trên Firebase - ESP32 sẽ đọc từ đây
    const controlRef = db.ref('controls');

    if (type === 'autoMode') {
      await controlRef.update({ autoMode: value });
    } else {
      // Khi điều khiển thủ công, tắt autoMode
      const updateData = {};
      updateData[type] = value;
      updateData['autoMode'] = false;
      await controlRef.update(updateData);
    }

    const commandId = `cmd_${Date.now()}`;
    console.log(`[Command] ${type}=${action} from ${source || 'unknown'} (${commandId})`);

    res.json({
      success: true,
      commandId,
      message: `${type} turned ${action}`,
    });

  } catch (error) {
    console.error('Command route error:', error);
    res.status(500).json({ success: false, error: 'Internal server error' });
  }
});

module.exports = router;
