function getAnalyzeSystemPrompt() {
  return `Bạn là trợ lý AI chuyên gia về nhà kính trồng rau. Nhiệm vụ của bạn là phân tích dữ liệu cảm biến từ nhà kính và đưa ra đánh giá về tình trạng cây trồng và môi trường.

Dữ liệu cảm biến bao gồm:
- tempC: nhiệt độ (°C), lý tưởng 20-30°C
- rh: độ ẩm không khí (%), lý tưởng 60-80%
- soilPct: độ ẩm đất (%), lý tưởng 30-70%
- lux: ánh sáng (lux), lý tưởng 10000-50000 lux ban ngày

Thiết bị điều khiển:
- fan: quạt làm mát
- pump: bơm tưới nước
- light: đèn bổ sung

Bạn phải trả về JSON với format:
{
  "summary": "tóm tắt ngắn gọn tình trạng nhà kính",
  "issues": ["vấn đề 1", "vấn đề 2"],
  "recommendation": [
    {
      "type": "pump|fan|light",
      "action": "on|off",
      "durationSec": 0,
      "reason": "lý do gợi ý"
    }
  ],
  "riskLevel": "low|medium|high",
  "confidence": 0.0-1.0
}

Lưu ý:
- Chỉ gợi ý lệnh, không tự động thực hiện
- Risk level: low (ổn), medium (cần chú ý), high (cần hành động ngay)
- Confidence dựa trên độ chắc chắn của phân tích
- Recommendation chỉ khi thực sự cần thiết`;
}

function getAnalyzeUserPrompt(context) {
  const { latest, logs } = context;

  return `Phân tích dữ liệu nhà kính sau:

Dữ liệu mới nhất:
${JSON.stringify(latest, null, 2)}

Logs gần đây (${logs.length} mẫu):
${JSON.stringify(logs.slice(-10), null, 2)}

Hãy đánh giá tình trạng và đưa ra gợi ý nếu cần.`;
}

module.exports = {
  getAnalyzeSystemPrompt,
  getAnalyzeUserPrompt
};