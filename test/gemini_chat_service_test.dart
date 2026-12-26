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

    test('generates speech with Gemini 2.5 Flash TTS and wraps PCM as WAV',
        () async {
      final pcmAudio = [0, 1, 2, 3];
      final client = MockClient((request) async {
        expect(
          request.url.path,
          '/v1beta/models/gemini-2.5-flash-preview-tts:generateContent',
        );
        expect(request.headers['x-goog-api-key'], 'test-api-key');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(
          body['contents'][0]['parts'][0]['text'],
          contains('ceria dan ramah'),
        );
        expect(body['contents'][0]['parts'][0]['text'],
            contains('Halo, aku EMO!'));
        expect(body['generationConfig']['responseModalities'], ['AUDIO']);
        expect(
          body['generationConfig']['speechConfig']['voiceConfig']
              ['prebuiltVoiceConfig']['voiceName'],
          'Aoede',
        );

        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'inlineData': {
                        'mimeType': 'audio/L16;rate=24000',
                        'data': base64Encode(pcmAudio),
                      },
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final service = GeminiChatService(
        client: client,
        apiKey: 'test-api-key',
      );

      final audio = await service.synthesizeSpeech(
        text: 'Halo, aku EMO!',
        personality: 'ceria dan ramah',
      );

      expect(audio.length, 44 + pcmAudio.length);
      expect(audio.sublist(0, 4), [0x52, 0x49, 0x46, 0x46]);
      expect(audio.sublist(8, 12), [0x57, 0x41, 0x56, 0x45]);
      expect(audio[4], 36 + pcmAudio.length);
      expect(audio.sublist(44), pcmAudio);
      service.close();
    });
  });
}
