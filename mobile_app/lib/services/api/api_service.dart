import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// ApiService - Gọi Backend API
/// Backend chạy trên http://localhost:3000 (web) hoặc 10.0.2.2:3000 (android emulator)
///
/// Thay đổi BASE_URL nếu backend chạy trên server khác
class ApiService {
  // ⚠️ Thay đổi URL này nếu backend không chạy local
  static String get BASE_URL {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    return 'http://10.0.2.2:3000';
  }

  // Timeout cho mỗi request (30 giây - Gemini API cần thời gian xử lý)
  static const Duration TIMEOUT = Duration(seconds: 30);

  /// Chat với AI
  ///
  /// Input:
  /// {
  ///   "deviceId": "greenhouse-01",
  ///   "zoneId": "zone-a",
  ///   "message": "Cây ổn không?"
  /// }
  Future<ChatResponse> chat({
    required String deviceId,
    required String zoneId,
    required String message,
  }) async {
    try {
      final url = Uri.parse('$BASE_URL/api/chat');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceId': deviceId,
              'zoneId': zoneId,
              'message': message,
            }),
          )
          .timeout(TIMEOUT);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ChatResponse(
          success: true,
          reply: data['reply'] ?? '',
          message: data['userMessage'] ?? '',
        );
      } else {
        return ChatResponse(
          success: false,
          error: 'Lỗi từ backend: ${response.statusCode}',
        );
      }
    } catch (e) {
      return ChatResponse(
        success: false,
        error: 'Lỗi kết nối: $e',
      );
    }
  }

  /// Phân tích zone
  ///
  /// Input:
  /// {
  ///   "deviceId": "greenhouse-01",
  ///   "zoneId": "zone-a"
  /// }
  Future<AnalyzeResponse> analyze({
    required String deviceId,
    required String zoneId,
  }) async {
    try {
      final url = Uri.parse('$BASE_URL/api/analyze');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'deviceId': deviceId,
              'zoneId': zoneId,
            }),
          )
          .timeout(TIMEOUT);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final analysis = data['analysis'] ?? {};

        return AnalyzeResponse(
          success: true,
          summary: analysis['summary'] ?? '',
          issues: List<String>.from(analysis['issues'] ?? []),
          recommendations: _parseRecommendations(analysis['recommendation']),
          riskLevel: analysis['riskLevel'] ?? 'low',
          confidence: (analysis['confidence'] ?? 0.0).toDouble(),
        );
      } else {
        return AnalyzeResponse(
          success: false,
          error: 'Lỗi từ backend: ${response.statusCode}',
        );
      }
    } catch (e) {
      return AnalyzeResponse(
        success: false,
        error: 'Lỗi kết nối: $e',
      );
    }
  }

  /// Gửi command điều khiển
  ///
  /// Input:
  /// {
  ///   "deviceId": "greenhouse-01",
  ///   "zoneId": "zone-a",
  ///   "type": "pump",
  ///   "action": "on",
  ///   "durationSec": 15,
  ///   "source": "user"
  /// }
  Future<CommandResponse> sendCommand({
    required String deviceId,
    required String zoneId,
    required String type, // pump, fan, light
    required String action, // on, off
    int? durationSec,
    String source = 'user',
  }) async {
    try {
      final url = Uri.parse('$BASE_URL/api/command');
      final Map<String, dynamic> body = {
        'deviceId': deviceId,
        'zoneId': zoneId,
        'type': type,
        'action': action,
        'source': source,
      };

      if (durationSec != null) {
        body['durationSec'] = durationSec;
      }

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(TIMEOUT);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return CommandResponse(
          success: true,
          commandId: data['commandId'] ?? '',
          message: 'Lệnh được gửi thành công',
        );
      } else {
        final errorData = jsonDecode(response.body);
        final errors = errorData['errors'] as List?;
        final errorMsg = errors?.isNotEmpty == true
            ? errors!.first
            : errorData['error'] ?? 'Lỗi không xác định';

        return CommandResponse(
          success: false,
          error: errorMsg,
        );
      }
    } catch (e) {
      return CommandResponse(
        success: false,
        error: 'Lỗi kết nối: $e',
      );
    }
  }

  /// Áp dụng ngưỡng do AI đề xuất
  Future<bool> applyThresholds(Map<String, dynamic> thresholds) async {
    try {
      final url = Uri.parse('$BASE_URL/api/apply-thresholds');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'thresholds': thresholds}),
          )
          .timeout(TIMEOUT);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Helper: Parse recommendations từ API
  static List<Recommendation> _parseRecommendations(
      dynamic recommendationsData) {
    if (recommendationsData == null) return [];

    if (recommendationsData is List) {
      return recommendationsData
          .map((item) => Recommendation(
                type: item['type'] ?? '',
                action: item['action'] ?? '',
                durationSec: item['durationSec'] ?? 0,
                reason: item['reason'] ?? '',
              ))
          .toList();
    }
    return [];
  }

  /// Health check - kiểm tra backend có chạy không
  Future<bool> healthCheck() async {
    try {
      final url = Uri.parse('$BASE_URL/health');
      final response = await http.get(url).timeout(TIMEOUT);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

// ============================================
// Response Models
// ============================================

/// Phản hồi chat
class ChatResponse {
  final bool success;
  final String reply;
  final String message;
  final String? error;

  ChatResponse({
    required this.success,
    this.reply = '',
    this.message = '',
    this.error,
  });
}

/// Phản hồi phân tích
class AnalyzeResponse {
  final bool success;
  final String summary;
  final List<String> issues;
  final List<Recommendation> recommendations;
  final String riskLevel; // low, medium, high
  final double confidence; // 0.0 - 1.0
  final String? error;

  AnalyzeResponse({
    required this.success,
    this.summary = '',
    this.issues = const [],
    this.recommendations = const [],
    this.riskLevel = 'low',
    this.confidence = 0.0,
    this.error,
  });
}

/// Gợi ý command từ AI
class Recommendation {
  final String type; // pump, fan, light
  final String action; // on, off
  final int durationSec;
  final String reason; // soil_low, light_low, etc.

  Recommendation({
    required this.type,
    required this.action,
    required this.durationSec,
    required this.reason,
  });
}

/// Phản hồi command
class CommandResponse {
  final bool success;
  final String commandId;
  final String message;
  final String? error;

  CommandResponse({
    required this.success,
    this.commandId = '',
    this.message = '',
    this.error,
  });
}
