import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../services/api/api_service.dart';

/// Model cho ngưỡng đề xuất từ AI
class ThresholdSuggestion {
  final Map<String, dynamic> values;
  bool applied;

  ThresholdSuggestion({required this.values, this.applied = false});

  static const _labels = {
    'tHigh': ('Nhiệt độ bật quạt', '°C'),
    'tLow': ('Nhiệt độ tắt quạt', '°C'),
    'sDry': ('Đất khô bật bơm', ''),
    'sWet': ('Đất ướt tắt bơm', ''),
    'lDark': ('Tối bật đèn', 'lux'),
    'lBright': ('Sáng tắt đèn', 'lux'),
    'cHigh': ('CO₂ cao bật quạt', 'ppm'),
    'cLow': ('CO₂ thấp', 'ppm'),
  };

  String getLabel(String key) => _labels[key]?.$1 ?? key;
  String getUnit(String key) => _labels[key]?.$2 ?? '';
}

class Message {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final ThresholdSuggestion? suggestion;

  Message({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.suggestion,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Parse reply: tách text và threshold_suggestion
({String text, ThresholdSuggestion? suggestion}) _parseReply(String reply) {
  final regex = RegExp(r'```threshold_suggestion\s*\n?([\s\S]*?)```');
  final match = regex.firstMatch(reply);

  if (match != null) {
    final jsonStr = match.group(1)!.trim();
    final cleanText = reply.replaceAll(regex, '').trim();
    try {
      final map = Map<String, dynamic>.from(jsonDecode(jsonStr));
      return (text: cleanText, suggestion: ThresholdSuggestion(values: map));
    } catch (_) {
      return (text: reply, suggestion: null);
    }
  }
  return (text: reply, suggestion: null);
}

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({Key? key}) : super(key: key);

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final ApiService apiService = ApiService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<Message> _messages = [];
  bool _isLoading = false;

  static const String DEVICE_ID = "greenhouse-01";
  static const String ZONE_ID = "zone-a";

  // Gợi ý câu hỏi nhanh
  static const List<String> _quickQuestions = [
    '🌡️ Tình trạng nhà kính?',
    '💧 Nên tưới cây không?',
    '⚙️ Đề xuất ngưỡng tối ưu',
    '🌱 Cây đang ổn không?',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage([String? overrideText]) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(Message(text: text, isUser: true));
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      final response = await apiService.chat(
        deviceId: DEVICE_ID,
        zoneId: ZONE_ID,
        message: text,
      );

      if (response.success) {
        final parsed = _parseReply(response.reply);
        setState(() {
          _messages.add(Message(
            text: parsed.text,
            isUser: false,
            suggestion: parsed.suggestion,
          ));
        });
      } else {
        setState(() {
          _messages.add(Message(
            text: 'Lỗi: ${response.error ?? "Không thể kết nối"}',
            isUser: false,
          ));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(Message(text: 'Lỗi kết nối: $e', isUser: false));
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  Future<void> _applyThreshold(ThresholdSuggestion suggestion) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.tune, color: Colors.green[700]),
            const SizedBox(width: 8),
            const Text('Xác nhận thay đổi ngưỡng'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('AI đề xuất thay đổi các ngưỡng sau:'),
            const SizedBox(height: 12),
            ...suggestion.values.entries.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(suggestion.getLabel(e.key),
                          style: const TextStyle(fontSize: 14)),
                      Text('${e.value} ${suggestion.getUnit(e.key)}',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green[700])),
                    ],
                  ),
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Áp dụng'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[600],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ok = await apiService.applyThresholds(suggestion.values);
      if (ok) {
        setState(() => suggestion.applied = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Đã cập nhật ngưỡng thành công!'),
                ],
              ),
              backgroundColor: Colors.green[600],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Lỗi khi cập nhật ngưỡng'),
              backgroundColor: Colors.red[400],
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F0),
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white24,
              child: Icon(Icons.smart_toy, size: 20, color: Colors.white),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Trợ lý AI',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Chuyên gia nhà kính',
                    style:
                        TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.green[700],
        elevation: 2,
      ),
      body: Column(
        children: [
          Expanded(
            child:
                _messages.isEmpty ? _buildWelcome() : _buildMessageList(),
          ),
          if (_isLoading) _buildTypingIndicator(),
          if (_messages.isEmpty) _buildQuickQuestions(),
          _buildInputArea(),
        ],
      ),
    );
  }

  /// Màn hình chào mừng khi chưa có tin nhắn
  Widget _buildWelcome() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.eco, size: 48, color: Colors.green[600]),
            ),
            const SizedBox(height: 16),
            Text(
              'Xin chào! 👋',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[800]),
            ),
            const SizedBox(height: 8),
            Text(
              'Tôi là trợ lý AI giúp bạn chăm sóc nhà kính.\nHỏi tôi bất cứ điều gì!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  /// Các gợi ý câu hỏi nhanh
  Widget _buildQuickQuestions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _quickQuestions
            .map((q) => InkWell(
                  onTap: () => _sendMessage(q),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(q,
                        style: TextStyle(
                            fontSize: 13, color: Colors.green[700])),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  /// Hiệu ứng "đang gõ..."
  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 16, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.green[400]),
            ),
            const SizedBox(width: 10),
            Text('AI đang suy nghĩ...',
                style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 13,
                    fontStyle: FontStyle.italic)),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 2),
              child: CircleAvatar(
                radius: 14,
                backgroundColor: Colors.green[100],
                child: Icon(Icons.smart_toy,
                    size: 16, color: Colors.green[700]),
              ),
            ),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? Colors.green[600] : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 4,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.black87,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
                // Card đề xuất ngưỡng
                if (message.suggestion != null)
                  _buildThresholdCard(message.suggestion!),
                // Timestamp
                Padding(
                  padding:
                      const EdgeInsets.only(top: 3, left: 4, right: 4),
                  child: Text(
                    '${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                    style:
                        TextStyle(fontSize: 10, color: Colors.grey[400]),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 6),
        ],
      ),
    );
  }

  /// Card hiển thị ngưỡng đề xuất với nút "Áp dụng"
  Widget _buildThresholdCard(ThresholdSuggestion suggestion) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: suggestion.applied ? Colors.green[50] : Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: suggestion.applied
              ? Colors.green.shade300
              : Colors.orange.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                suggestion.applied ? Icons.check_circle : Icons.tune,
                size: 18,
                color: suggestion.applied
                    ? Colors.green[700]
                    : Colors.orange[700],
              ),
              const SizedBox(width: 6),
              Text(
                suggestion.applied
                    ? 'Đã áp dụng ngưỡng'
                    : 'Đề xuất thay đổi ngưỡng',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: suggestion.applied
                      ? Colors.green[700]
                      : Colors.orange[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...suggestion.values.entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const Icon(Icons.arrow_right,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('${suggestion.getLabel(e.key)}: ',
                        style: const TextStyle(fontSize: 13)),
                    Text(
                      '${e.value} ${suggestion.getUnit(e.key)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              )),
          if (!suggestion.applied) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _applyThreshold(suggestion),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Áp dụng ngưỡng này'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  decoration: const InputDecoration(
                    hintText: 'Hỏi về nhà kính của bạn...',
                    hintStyle:
                        TextStyle(fontSize: 14, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                  style: const TextStyle(fontSize: 15),
                  onSubmitted: (_) => _sendMessage(),
                  textInputAction: TextInputAction.send,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.green[600],
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _isLoading ? null : () => _sendMessage(),
                icon: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 22),
                padding: const EdgeInsets.all(10),
                constraints: const BoxConstraints(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
