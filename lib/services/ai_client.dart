import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/character.dart';
import '../models/chat_message.dart';

class AiClient {
  AiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _endpoint(String baseUrl, String path) {
    final normalized = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$normalized/$path');
  }

  Map<String, String> _headers(String apiKey) => {
        'Authorization': 'Bearer \${apiKey.trim()}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  String _responseError(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map) {
        final error = body['error'];
        if (error is Map && error['message'] is String) {
          return error['message'] as String;
        }
        if (body['message'] is String) return body['message'] as String;
      }
    } on FormatException {
      // The provider may return a plain-text error.
    }
    final plain = response.body.trim();
    return plain.isEmpty ? 'Nhà cung cấp AI không trả về chi tiết lỗi.' : plain;
  }

  Future<String> sendChat({
    required String baseUrl,
    required String model,
    required String apiKey,
    required Character character,
    required String memory,
    required List<ChatMessage> history,
  }) async {
    final systemPrompt = [
      'Bạn là \${character.name}.',
      if (character.description.trim().isNotEmpty)
        'Mô tả nhân vật: \${character.description.trim()}',
      if (character.personality.trim().isNotEmpty)
        'Tính cách: \${character.personality.trim()}',
      if (memory.trim().isNotEmpty)
        'Trí nhớ được người dùng lưu cho câu chuyện này:\n\${memory.trim()}',
      'Hãy trả lời bằng ngôn ngữ người dùng đang sử dụng. Tôn trọng quyền tự quyết của người dùng trong nhập vai.',
    ].join('\n\n');

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      ...history
          .where((item) => item.role == 'user' || item.role == 'assistant')
          .toList()
          .take(40)
          .map((item) => {'role': item.role, 'content': item.content}),
    ];

    final response = await _client
        .post(
          _endpoint(baseUrl, 'chat/completions'),
          headers: _headers(apiKey),
          body: jsonEncode({
            'model': model.trim(),
            'messages': messages,
            'temperature': 0.8,
          }),
        )
        .timeout(const Duration(seconds: 75));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Lỗi API HTTP \${response.statusCode}: \${_responseError(response)}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map ||
        decoded['choices'] is! List ||
        (decoded['choices'] as List).isEmpty) {
      throw Exception('Phản hồi API không có choices hợp lệ.');
    }
    final first = (decoded['choices'] as List).first;
    if (first is! Map || first['message'] is! Map) {
      throw Exception('Phản hồi API không có nội dung tin nhắn.');
    }
    final content = (first['message'] as Map)['content'];
    if (content is String && content.trim().isNotEmpty) return content.trim();
    if (content is List) {
      final text = content
          .whereType<Map>()
          .map((part) => part['text'])
          .whereType<String>()
          .join('\n')
          .trim();
      if (text.isNotEmpty) return text;
    }
    throw Exception('AI trả về nội dung rỗng hoặc định dạng không hỗ trợ.');
  }

  Future<String> generateImage({
    required String baseUrl,
    required String model,
    required String apiKey,
    required String prompt,
  }) async {
    final response = await _client
        .post(
          _endpoint(baseUrl, 'images/generations'),
          headers: _headers(apiKey),
          body: jsonEncode({
            'model': model.trim(),
            'prompt': prompt.trim(),
            'n': 1,
            'size': '1024x1024',
            'response_format': 'url',
          }),
        )
        .timeout(const Duration(seconds: 120));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Lỗi tạo ảnh HTTP \${response.statusCode}: \${_responseError(response)}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['data'] is! List ||
        (decoded['data'] as List).isEmpty) {
      throw Exception('Nhà cung cấp không trả về dữ liệu ảnh hợp lệ.');
    }
    final first = (decoded['data'] as List).first;
    if (first is! Map || first['url'] is! String) {
      throw Exception(
        'Nhà cung cấp không trả về URL ảnh. OOC Infinity hiện yêu cầu phản hồi ảnh dạng URL.',
      );
    }
    final url = first['url'] as String;
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw Exception('Nhà cung cấp trả về URL ảnh không hợp lệ.');
    }
    return url;
  }

  void close() => _client.close();
}
