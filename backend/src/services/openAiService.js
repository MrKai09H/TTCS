const { GoogleGenerativeAI } = require('@google/generative-ai');

const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);

// Danh sách model ưu tiên: gemma-3-27b-it có 14,400 RPD (free tier cao nhất)
const MODELS = ['gemma-3-27b-it', 'gemini-2.0-flash', 'gemini-2.5-flash'];

class OpenAiService {
  // Retry với fallback models khi bị 503/429
  async _callWithRetry(prompt) {
    for (let i = 0; i < MODELS.length; i++) {
      const modelName = MODELS[i];
      try {
        const model = genAI.getGenerativeModel({ model: modelName });
        const result = await model.generateContent(prompt);
        return result.response.text();
      } catch (error) {
        const isRetryable = error.status === 503 || error.status === 429
          || error.message?.includes('503') || error.message?.includes('429');
        console.warn(`Model ${modelName} failed (${error.status || 'unknown'}), ${i < MODELS.length - 1 ? 'trying next...' : 'no more models'}`);
        if (i < MODELS.length - 1 && isRetryable) {
          await new Promise(r => setTimeout(r, 500));
          continue;
        }
        throw error;
      }
    }
  }

  async analyzeGreenhouseData(systemPrompt, userPrompt) {
    try {
      const prompt = `${systemPrompt}\n\nIMPORTANT: Return ONLY valid JSON, no markdown code blocks.\n\nUser: ${userPrompt}`;
      let text = (await this._callWithRetry(prompt)).trim();
      if (text.startsWith('```')) {
        text = text.replace(/^```(?:json)?\s*\n?/, '').replace(/\n?```\s*$/, '');
      }
      return JSON.parse(text);
    } catch (error) {
      console.error('Gemini analyze error:', error);
      throw new Error('Failed to analyze data with Gemini. ' + error.message);
    }
  }

  async chatWithAssistant(systemPrompt, userPrompt) {
    try {
      const prompt = `${systemPrompt}\n\nUser: ${userPrompt}`;
      return await this._callWithRetry(prompt);
    } catch (error) {
      console.error('Gemini chat error:', error);
      throw new Error('Gemini chat failed: ' + error.message);
    }
  }

  async generateNotificationContent(systemPrompt, userPrompt) {
    try {
      const prompt = `${systemPrompt}\n\nUser: ${userPrompt}`;
      return await this._callWithRetry(prompt);
    } catch (error) {
      console.error('Gemini notification error:', error);
      throw new Error('Failed to generate notification');
    }
  }
}

module.exports = new OpenAiService();