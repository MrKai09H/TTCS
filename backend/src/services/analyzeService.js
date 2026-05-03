const firebaseService = require('./firebaseService');
const openAiService = require('./openAiService');
const { getAnalyzeSystemPrompt, getAnalyzeUserPrompt } = require('../prompts/analyzePrompts');
const { validateRecommendations } = require('../utils/validation');

class AnalyzeService {
  async analyzeGreenhouse(deviceId, zoneId) {
    try {
      console.log(`Starting analysis for ${deviceId}/${zoneId}`);

      // Get latest telemetry
      const latestData = await firebaseService.getLatestTelemetry(deviceId, zoneId);
      console.log('Latest telemetry:', latestData);

      if (!latestData) {
        throw new Error('No telemetry data found');
      }

      // Get recent logs
      const recentLogs = await firebaseService.getRecentLogs(deviceId, zoneId, 30);
      const logsArray = recentLogs ? Object.values(recentLogs) : [];
      console.log(`Found ${logsArray.length} log entries`);

      // Prepare context
      const context = {
        latest: latestData,
        logs: logsArray,
        timestamp: new Date().toISOString()
      };

      // Get prompts
      const systemPrompt = getAnalyzeSystemPrompt();
      const userPrompt = getAnalyzeUserPrompt(context);

      // Call OpenAI
      console.log('Calling OpenAI...');
      const analysisResult = await openAiService.analyzeGreenhouseData(systemPrompt, userPrompt);
      console.log('Analysis result:', analysisResult);

      // Validate recommendations
      const validatedRecommendations = validateRecommendations(analysisResult.recommendation || []);
      console.log('Validated recommendations:', validatedRecommendations);

      // Save results
      console.log('Saving analysis result...');
      await firebaseService.saveAnalysisResult(deviceId, zoneId, {
        summary: analysisResult.summary,
        issues: analysisResult.issues,
        riskLevel: analysisResult.riskLevel,
        confidence: analysisResult.confidence
      });

      console.log('Saving recommendations...');
      await firebaseService.saveRecommendations(deviceId, zoneId, {
        recommendations: validatedRecommendations
      });

      console.log('Analysis completed successfully');
      return {
        summary: analysisResult.summary,
        issues: analysisResult.issues,
        recommendations: validatedRecommendations,
        riskLevel: analysisResult.riskLevel,
        confidence: analysisResult.confidence
      };

    } catch (error) {
      console.error('Analysis error:', error);
      throw error;
    }
  }
}

module.exports = new AnalyzeService();