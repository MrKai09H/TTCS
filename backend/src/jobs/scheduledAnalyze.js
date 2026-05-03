const cron = require('node-cron');
const analyzeService = require('../services/analyzeService');
const notificationService = require('../services/notificationService');

class ScheduledAnalyze {
  start() {
    // Run at 6:00, 12:00, 18:00 daily
    cron.schedule('0 6,12,18 * * *', async () => {
      console.log('Running scheduled analysis...');
      await this.runAnalysisForAllDevices();
    });

    // Optional: Run every 2 hours
    // cron.schedule('0 */2 * * *', async () => {
    //   console.log('Running 2-hour analysis...');
    //   await this.runAnalysisForAllDevices();
    // });

    console.log('Scheduled analysis started');
  }

  async runAnalysisForAllDevices() {
    try {
      // For demo, assume we have a list of devices/zones
      // In real implementation, you might fetch from Firebase or config
      const devices = [
        { deviceId: 'greenhouse-01', zoneId: 'zone-a' }
        // Add more as needed
      ];

      for (const { deviceId, zoneId } of devices) {
        try {
          console.log(`Analyzing ${deviceId}/${zoneId}...`);
          const result = await analyzeService.analyzeGreenhouse(deviceId, zoneId);
          await notificationService.createNotificationIfNeeded(deviceId, zoneId, result);
          console.log(`Analysis completed for ${deviceId}/${zoneId}`);
        } catch (error) {
          console.error(`Error analyzing ${deviceId}/${zoneId}:`, error);
        }
      }
    } catch (error) {
      console.error('Scheduled analysis error:', error);
    }
  }
}

module.exports = new ScheduledAnalyze();