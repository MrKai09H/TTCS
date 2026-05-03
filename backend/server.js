require('dotenv').config({ path: __dirname + '/.env' });

// Temporary: set env variables manually for testing
if (!process.env.FIREBASE_DATABASE_URL) {
  process.env.FIREBASE_DATABASE_URL = 'https://uddd-e0e1f-default-rtdb.firebaseio.com/';
}
if (!process.env.PORT) {
  process.env.PORT = '3000';
}
if (!process.env.FIREBASE_SERVICE_ACCOUNT_KEY_PATH) {
  process.env.FIREBASE_SERVICE_ACCOUNT_KEY_PATH = './firebase-service-account.json';
}

console.log('Environment variables loaded:');
console.log('OPENAI_API_KEY exists:', !!process.env.OPENAI_API_KEY);
console.log('FIREBASE_DATABASE_URL:', process.env.FIREBASE_DATABASE_URL);
console.log('FIREBASE_SERVICE_ACCOUNT_KEY_PATH:', process.env.FIREBASE_SERVICE_ACCOUNT_KEY_PATH);
console.log('PORT:', process.env.PORT);

const express = require('express');
const cors = require('cors');
const cron = require('node-cron');
const analyzeRoute = require('./src/routes/analyze');
const chatRoute = require('./src/routes/chat');
const commandRoute = require('./src/routes/command');
const scheduledAnalyze = require('./src/jobs/scheduledAnalyze');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors({
  origin: true, // cho phép tất cả origin: dev dễ test web + device
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  credentials: true,
}));
app.use(express.json());

// Routes
app.use('/api', analyzeRoute);
app.use('/api', chatRoute);
app.use('/api', commandRoute);

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

// Start server
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});

// Schedule jobs
scheduledAnalyze.start();