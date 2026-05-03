const firebaseService = require('./firebaseService');
const openAiService = require('./openAiService');
const { getNotificationSystemPrompt, getNotificationUserPrompt } = require('../prompts/notificationPrompts');

class NotificationService {
  async createNotificationIfNeeded(deviceId, zoneId, analysisResult) {
    try {
      console.log('Checking if notification needed...');

      // Check if notification is needed
      const riskLevel = analysisResult.riskLevel;
      const hasIssues = analysisResult.issues && analysisResult.issues.length > 0;
      const hasRecommendations = analysisResult.recommendations && analysisResult.recommendations.length > 0;

      console.log(`Risk level: ${riskLevel}, hasIssues: ${hasIssues}, hasRecommendations: ${hasRecommendations}`);

      if (riskLevel === 'low' && !hasIssues && !hasRecommendations) {
        console.log('No notification needed');
        return null; // No notification needed
      }

      console.log('Creating notification...');

      // Generate notification content
      const systemPrompt = getNotificationSystemPrompt();
      const userPrompt = getNotificationUserPrompt(analysisResult);

      const notificationContent = await openAiService.generateNotificationContent(systemPrompt, userPrompt);
      console.log('Notification content:', notificationContent);

      // Create notification object
      const notification = {
        title: 'Cảnh báo Nhà kính',
        message: notificationContent,
        type: riskLevel === 'high' ? 'urgent' : 'info',
        riskLevel: riskLevel,
        timestamp: new Date().toISOString()
      };

      console.log('Saving notification to Firebase...');
      // Save to Firebase
      await firebaseService.saveNotification(deviceId, zoneId, notification);
      console.log('Notification saved successfully');

      return notification;

    } catch (error) {
      console.error('Notification creation error:', error);
      throw error;
    }
  }
}

module.exports = new NotificationService();