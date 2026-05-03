// Script to populate test data in Firebase
const admin = require('firebase-admin');
const path = require('path');

// Load env
require('dotenv').config({ path: __dirname + '/.env' });
if (!process.env.FIREBASE_DATABASE_URL) {
  process.env.FIREBASE_DATABASE_URL = 'https://uddd-e0e1f-default-rtdb.firebaseio.com/';
}

const serviceAccount = require(path.resolve(__dirname, './firebase-service-account.json'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: process.env.FIREBASE_DATABASE_URL
});

const db = admin.database();

async function populateTestData() {
  try {
    // Test telemetry data
    const telemetryRef = db.ref('devices/greenhouse-01/zones/zone-a/telemetry/latest');
    await telemetryRef.set({
      tempC: 28.5,
      rh: 65,
      soilPct: 45,
      lux: 12000,
      fan: false,
      pump: false,
      light: false,
      autoMode: true,
      timestamp: admin.database.ServerValue.TIMESTAMP
    });

    // Test logs (recent 10 samples)
    const logsRef = db.ref('devices/greenhouse-01/zones/zone-a/logs');
    const logs = [];
    for (let i = 0; i < 10; i++) {
      logs.push({
        tempC: 28 + Math.random() * 5,
        rh: 60 + Math.random() * 20,
        soilPct: 40 + Math.random() * 20,
        lux: 10000 + Math.random() * 10000,
        fan: Math.random() > 0.8,
        pump: Math.random() > 0.9,
        light: Math.random() > 0.7,
        autoMode: true,
        timestamp: Date.now() - (i * 60000) // 1 minute intervals
      });
    }

    // Set logs with keys
    const logsData = {};
    logs.forEach((log, index) => {
      logsData[`log_${index}`] = log;
    });
    await logsRef.set(logsData);

    console.log('✅ Test data populated successfully!');
    console.log('Telemetry:', await telemetryRef.once('value').then(s => s.val()));
    console.log('Logs count:', Object.keys(logsData).length);

    process.exit(0);
  } catch (error) {
    console.error('❌ Error populating test data:', error);
    process.exit(1);
  }
}

populateTestData();