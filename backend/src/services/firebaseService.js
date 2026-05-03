const admin = require('firebase-admin');
const path = require('path');

// Use absolute path for service account
const serviceAccountPath = path.resolve(__dirname, '../../firebase-service-account.json');
console.log('Firebase service account path:', serviceAccountPath);

const serviceAccount = require(serviceAccountPath);

console.log('Firebase Database URL:', process.env.FIREBASE_DATABASE_URL);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: process.env.FIREBASE_DATABASE_URL
});

const db = admin.database();

class FirebaseService {
  // Read telemetry/latest - đọc từ /sensorData (nơi ESP32 ghi)
  async getLatestTelemetry(deviceId, zoneId) {
    // Thử đọc từ path cũ trước
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/telemetry/latest`);
    const snapshot = await ref.once('value');
    if (snapshot.val()) return snapshot.val();

    // Fallback: đọc entry mới nhất từ /sensorData (ESP32 POST vào đây)
    const sensorRef = db.ref('sensorData');
    const sensorSnapshot = await sensorRef.orderByKey().limitToLast(1).once('value');
    if (sensorSnapshot.val()) {
      const entries = sensorSnapshot.val();
      const latest = Object.values(entries)[0];
      return latest;
    }
    return null;
  }

  // Read recent logs - đọc từ /sensorData
  async getRecentLogs(deviceId, zoneId, limit = 30) {
    // Thử path cũ trước
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/logs`);
    const snapshot = await ref.orderByKey().limitToLast(limit).once('value');
    if (snapshot.val()) return snapshot.val();

    // Fallback: đọc từ /sensorData
    const sensorRef = db.ref('sensorData');
    const sensorSnapshot = await sensorRef.orderByKey().limitToLast(limit).once('value');
    return sensorSnapshot.val();
  }

  // Write analysis result
  async saveAnalysisResult(deviceId, zoneId, result) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/insights/latest`);
    await ref.set({
      ...result,
      timestamp: admin.database.ServerValue.TIMESTAMP
    });
  }

  // Save recommendations
  async saveRecommendations(deviceId, zoneId, recommendations) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/recommendations/latest`);
    await ref.set({
      ...recommendations,
      timestamp: admin.database.ServerValue.TIMESTAMP
    });
  }

  // Save notification
  async saveNotification(deviceId, zoneId, notification) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/notifications/latest`);
    await ref.set({
      ...notification,
      timestamp: admin.database.ServerValue.TIMESTAMP,
      read: false
    });
  }

  // Save chat history
  async saveChatHistory(deviceId, zoneId, chat) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/chat/history`);
    const newChatRef = ref.push();
    await newChatRef.set({
      ...chat,
      timestamp: admin.database.ServerValue.TIMESTAMP
    });
  }

  // Get latest analysis
  async getLatestAnalysis(deviceId, zoneId) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/insights/latest`);
    const snapshot = await ref.once('value');
    return snapshot.val();
  }

  // Get recent chat history
  async getRecentChatHistory(deviceId, zoneId, limit = 10) {
    const ref = db.ref(`devices/${deviceId}/zones/${zoneId}/chat/history`);
    const snapshot = await ref.orderByKey().limitToLast(limit).once('value');
    return snapshot.val();
  }

  // Get current thresholds from controls/thresholds
  async getCurrentThresholds() {
    const ref = db.ref('controls/thresholds');
    const snapshot = await ref.once('value');
    return snapshot.val();
  }

  // Update thresholds in controls/thresholds
  async updateThresholds(thresholds) {
    const ref = db.ref('controls/thresholds');
    await ref.update(thresholds);
  }
}

module.exports = new FirebaseService();