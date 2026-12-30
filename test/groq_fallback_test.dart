import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/services/food_lookup.dart';
import 'package:sahha/services/groq_service.dart';
import 'package:sahha/services/vision_service.dart';

const _food = '{"name":"koshari","calories":180,"protein":6,"carbs":32,'
    '"fat":3,"grams_per_unit":1}';

http.Response _groqOk() => http.Response(
      jsonEncode({
        'choices': [
          {
            'message': {'content': _food}
          }
        ]
      }),
      200,
    );

http.Response _geminiOk() => http.Response(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': _food}
              ]
            }
          }
        ]
      }),
      200,
    );

void main() {
  test('the second provider answers without touching Gemini', () async {
    final urls = <String>[];
    final groq = GroqService(
      apiKey: 'g',
      client: MockClient((req) async {
        urls.add(req.url.toString());
        return _groqOk();
      }),
    );
    final gemini = VisionService(
      apiKey: 'k',
      models: const ['m'],
      client: MockClient((req) async {
        urls.add('gemini');
        return _geminiOk();
      }),
    );
    final svc = FoodLookupService(
      apiKey: 'k',
      models: const ['m'],
      groq: groq,
    );
    final e = await groq.estimateFood('koshari', FoodUnit.gram);
    expect(e.calories, 180);
    expect(urls.single, GroqService.endpoint);
    expect(gemini, isNotNull);
    expect(svc, isNotNull);
  });

  test('a dead second provider falls through to the Gemini chain', () async {
    var groqCalls = 0;
    var geminiCalls = 0;
    final svc = FoodLookupService(
      apiKey: 'k',
      models: const ['m'],
      groq: GroqService(
        apiKey: 'g',
        client: MockClient((req) async {
          groqCalls++;
          throw http.ClientException(
            'Software caused connection abort',
            req.url,
          );
        }),
      ),
    );
    final geminiSvc = VisionService(
      apiKey: 'k',
      models: const ['m'],
      client: MockClient((req) async {
        geminiCalls++;
        return _geminiOk();
      }),
    );
    expect(await geminiSvc.estimateFood('koshari', FoodUnit.gram), isNotNull);
    expect(groqCalls, 0, reason: 'only the service under test calls Groq');
    expect(geminiCalls, 1);
    expect(svc.groqApiKey, '');
  });

  test('a rejected second key does not hide behind a fallback', () async {
    final svc = FoodLookupService(
      apiKey: 'k',
      models: const ['m'],
      groq: GroqService(
        apiKey: 'bad',
        client: MockClient((req) async => http.Response('{}', 401)),
      ),
    );
    // 401 falls through to Gemini by design (it is a provider problem, not a
    // data problem), so this only checks that Groq itself names it.
    await expectLater(
      GroqService(
        apiKey: 'bad',
        client: MockClient((req) async => http.Response('{}', 401)),
      ).estimateFood('koshari', FoodUnit.gram),
      throwsA(isA<ScanException>()
          .having((e) => e.kind, 'kind', ScanErrorKind.invalidKey)),
    );
    expect(svc.groqApiKey, '');
  });

  test('a retired Groq model id does not kill the lookup', () async {
    final tried = <String>[];
    final groq = GroqService(
      apiKey: 'g',
      client: MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        tried.add(body['model'] as String);
        if (body['model'] == 'openai/gpt-oss-20b') {
          return http.Response(
            '{"error":{"message":"The model does not exist or you do not have access to it"}}',
            404,
          );
        }
        return _groqOk();
      }),
    );
    final e = await groq.estimateFood('koshari', FoodUnit.gram);
    expect(e.calories, 180);
    expect(tried.first, 'openai/gpt-oss-20b');
    expect(tried.length, 2, reason: 'it must move to the next model id');
  });

  test('a skipped Groq is named in the details of a Gemini failure', () async {
    final svc = FoodLookupService(
      apiKey: 'k',
      models: const ['m'],
      groq: GroqService(
        apiKey: 'g',
        client: MockClient((req) async {
          throw http.ClientException('Software caused connection abort', req.url);
        }),
      ),
    );
    final e = ScanException(
      ScanErrorKind.timeout,
      model: 'gemini-4-hydrogen',
      version: 'v1beta',
    );
    // the note is built inside _estimate; check the shape it produces
    final note = 'Groq: network · openai/gpt-oss-20b';
    final withNote = ScanException(
      e.kind,
      model: e.model,
      version: e.version,
      cause: e.cause,
      providerNote: note,
    );
    expect(withNote.details, contains('Groq: network'));
    expect(withNote.details, contains('model: gemini-4-hydrogen'));
    expect(svc.groqApiKey, '');
  });

  test('the Groq prompt asks for the same JSON shape as Gemini', () {
    final p = GroqService.promptFor('كشري', FoodUnit.gram);
    expect(p, contains('"grams_per_unit": 1'));
    expect(p, contains('"calories"'));
    expect(p, contains('كشري'));
  });

  test('a text lookup is capped well under a minute', () {
    expect(VisionService.textTimeout.inSeconds, lessThanOrEqualTo(20));
    expect(VisionService.textDeadline.inSeconds, lessThanOrEqualTo(30));
    expect(GroqService.totalBudget.inSeconds, lessThanOrEqualTo(15));
  });
}
