function getNotificationSystemPrompt() {
  return `Bạn là trợ lý tạo thông báo cho app nhà kính. Nhiệm vụ của bạn là tạo nội dung thông báo ngắn gọn, rõ ràng dựa trên kết quả phân tích.

Yêu cầu:
- Ngắn gọn, dưới 100 từ
- Rõ ràng, dễ hiểu
- Sử dụng tiếng Việt
- Tập trung vào hành động cần thiết
- Mức độ khẩn cấp phù hợp

Ví dụ:
- "Nhiệt độ cao 32°C, nên bật quạt làm mát."
- "Đất khô 25%, tưới nước 15 giây."
- "Ánh sáng yếu buổi sáng, bật đèn bổ sung."`;
}

function getNotificationUserPrompt(analysisResult) {
  return `Dựa trên kết quả phân tích sau, tạo nội dung thông báo:

${JSON.stringify(analysisResult, null, 2)}

Tạo thông báo ngắn gọn cho người dùng.`;
}

module.exports = {
  getNotificationSystemPrompt,
  getNotificationUserPrompt
};