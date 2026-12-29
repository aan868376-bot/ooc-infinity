import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ooc_infinity/models/character.dart';
import 'package:ooc_infinity/models/chat_message.dart';
import 'package:ooc_infinity/services/ai_client.dart';

void main() {
  group('AiClient', () {
    test('sends chat completion with character memory and bearer key', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/v1/chat/completions');
        final authorization = request.headers.entries
            .firstWhere((entry) => entry.key.toLowerCase() == 'authorization')
            .value;
        expect(authorization, 'Bearer test-api-key');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['model'], 'test-chat-model');
        final messages = body['messages'] as List<dynamic>;
        expect(messages.first['content'], contains('saved memory'));
        expect(messages.last['content'], 'Hello');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'role': 'assistant', 'content': 'Hello back'}
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final ai = AiClient(client: client);
      final result = await ai.sendChat(
        baseUrl: 'https://example.test/v1/',
        model: 'test-chat-model',
        apiKey: 'test-api-key',
        character: const Character(
          id: 'c1',
          name: 'Aki',
          description: 'A careful guide',
          personality: 'Kind',
        ),
        memory: 'saved memory',
        history: [
          ChatMessage(
            id: 'm1',
            role: 'user',
            content: 'Hello',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        ],
      );
      expect(result, 'Hello back');
      ai.close();
    });

    test('accepts GPT image base64 response', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/v1/images/generations');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body.containsKey('response_format'), isFalse);
        return http.Response(
          jsonEncode({
            'data': [
              {'b64_json': base64Encode(utf8.encode('image-bytes'))}
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final ai = AiClient(client: client);
      final result = await ai.generateImage(
        baseUrl: 'https://example.test/v1',
        model: 'gpt-image-test',
        apiKey: 'test-api-key',
        prompt: 'A moonlit library',
      );
      expect(result, startsWith('data:image/png;base64,'));
      ai.close();
    });

    test('accepts URL image response from compatible providers', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'data': [
              {'url': 'https://cdn.example.test/image.png'}
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final ai = AiClient(client: client);
      final result = await ai.generateImage(
        baseUrl: 'https://example.test/v1',
        model: 'test-image-model',
        apiKey: 'test-api-key',
        prompt: 'A moonlit library',
      );
      expect(result, 'https://cdn.example.test/image.png');
      ai.close();
    });
  });
}
