import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:algoplay_ai/services/gemini_chat_service.dart';

void main() {
  group('GeminiChatService', () {
    test('sends character instructions and conversation history', () async {
      final client = MockClient((request) async {
        expect(request.url.path, contains('gemini-2.5-flash:generateContent'));
        expect(request.headers['x-goog-api-key'], 'test-api-key');
        expect(request.url.queryParameters, isEmpty);

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final instruction = body['systemInstruction']['parts'][0]['text'];
        expect(instruction, contains('EMO Robot'));
        expect(instruction, contains('ceria dan ramah'));

        final contents = body['contents'] as List<dynamic>;
        expect(contents, hasLength(2));
        expect(contents.first['role'], 'user');
        expect(contents.first['parts'][0]['text'], 'Hai EMO');
        expect(contents.last['parts'][0]['text'], 'Jelaskan perulangan');

        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Perulangan menjalankan instruksi berulang.'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final service = GeminiChatService(client: client, apiKey: 'test-api-key');

      final answer = await service.sendMessage(
        question: 'Jelaskan perulangan',
        characterName: 'EMO Robot',
        personality: 'ceria dan ramah',
        history: const [
          {'role': 'user', 'text': 'Hai EMO'},
        ],
      );

      expect(answer, 'Perulangan menjalankan instruksi berulang.');
      service.close();
    });

    test('reports missing API key without making a request', () async {
      final client = MockClient((_) async {
        fail('Request should not be sent without an API key.');
      });
      final service = GeminiChatService(client: client, apiKey: '');

      await expectLater(
        service.sendMessage(
          question: 'Halo',
          characterName: 'EMO Robot',
          personality: 'ramah',
          history: const [],
        ),
        throwsA(isA<GeminiChatException>()),
      );
      service.close();
    });

    test('generates speech with Gemini 3.8 Flash TTS', () async {
      final expectedAudio = [82, 73, 70, 70, 0, 0, 0, 0, 87, 65, 86, 69];
      final client = MockClient((request) async {
        expect(request.url.path, '/v1beta/interactions');
        expect(request.headers['x-goog-api-key'], 'test-api-key');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['model'], 'gemini-3.8-flash-tts');
        expect(body['response_format']['type'], 'audio');
        expect(
          body['generation_config']['speech_config'][0]['voice'],
          'Kore',
        );
        expect(
          body['input'][0]['content'][0]['annotations'][0]['style'],
          contains('ceria dan ramah'),
        );

        return http.Response(
          jsonEncode({
            'steps': [
              {
                'type': 'model_output',
                'content': [
                  {
                    'type': 'audio',
                    'data': base64Encode(expectedAudio),
                  },
                ],
              },
            ],
          }),
          200,
        );
      });
      final service = GeminiChatService(
        client: client,
        apiKey: 'test-api-key',
        ttsModel: 'gemini-3.8-flash-tts',
      );

      final audio = await service.synthesizeSpeech(
        text: 'Halo, aku EMO!',
        personality: 'ceria dan ramah',
      );

      expect(audio, expectedAudio);
      service.close();
    });
  });
}
