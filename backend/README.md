# Greenhouse AI Backend

Backend AI cho hệ thống nhà kính IoT sử dụng Node.js, Express, Firebase và OpenAI.

## Cài đặt

1. Cài đặt dependencies:
```bash
cd backend
npm install
```

2. Tạo file Firebase service account key và đặt vào thư mục backend.

3. Cập nhật file `.env`:
```
OPENAI_API_KEY=your_openai_api_key
FIREBASE_SERVICE_ACCOUNT_KEY_PATH=./serviceAccountKey.json
FIREBASE_DATABASE_URL=https://your-project.firebaseio.com
PORT=3000
```

## Chạy

```bash
npm start
```

Hoặc development mode:
```bash
npm run dev
```

## API Endpoints

### POST /api/analyze
Phân tích dữ liệu nhà kính ngay lập tức.

Request:
```json
{
  "deviceId": "greenhouse-01",
  "zoneId": "zone-a"
}
```

Response:
```json
{
  "success": true,
  "data": {
    "summary": "Nhà kính ổn định",
    "issues": [],
    "recommendations": [],
    "riskLevel": "low",
    "confidence": 0.9
  },
  "notification": null
}
```

### POST /api/chat
Chat với trợ lý AI.

Request:
```json
{
  "deviceId": "greenhouse-01",
  "zoneId": "zone-a",
  "message": "Cây hôm nay có ổn không?"
}
```

Response:
```json
{
  "success": true,
  "reply": "Dựa trên dữ liệu cảm biến, nhà kính đang ở tình trạng tốt..."
}
```

## Firebase Structure

```
devices/
  {deviceId}/
    zones/
      {zoneId}/
        telemetry/
          latest: {...}
        logs/: {...}
        insights/
          latest: {...}
        recommendations/
          latest: {...}
        notifications/
          latest: {...}
        chat/
          history/: {...}
```

## Lưu ý

- Đảm bảo Firebase Realtime Database rules cho phép đọc/ghi.
- OpenAI API key cần có đủ quota.
- Cron job chạy định kỳ lúc 6:00, 12:00, 18:00.