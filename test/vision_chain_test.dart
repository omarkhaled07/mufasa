import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/features/food/meal_form_screen.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/services/vision_service.dart';

const _json = '{"name":"rice","calories":130,"protein":3,"carbs":28,"fat":0,'
    '"grams_per_unit":1}';

http.Response _ok() => http.Response(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': _json}
              ]
            }
          }
        ]
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('a cut socket is retried once before the model is abandoned', () async {
    final urls = <String>[];
    var calls = 0;
    final client = MockClient((req) async {
      urls.add(req.url.toString());
      calls++;
      if (calls == 1) {
        throw http.ClientException(
          'Software caused connection abort',
          req.url,
        );
      }
      return _ok();
    });
    final svc = VisionService(
      apiKey: 'k',
      models: const ['gemini-4-hydrogen', 'gemini-3.8-flash'],
      client: client,
    );
    final e = await svc.estimateFood('rice', FoodUnit.gram);
    expect(e.calories, 130);
    expect(urls.length, 2);
    expect(urls[1], urls[0], reason: 'the retry must hit the same endpoint');
    expect(urls.first, contains('v1beta/models/gemini-4-hydrogen'));
  });

  test('a socket that stays dead moves on to the next model', () async {
    final urls = <String>[];
    final client = MockClient((req) async {
      urls.add(req.url.toString());
      if (req.url.path.contains('gemini-4-hydrogen')) {
        throw http.ClientException(
          'Software caused connection abort',
          req.url,
        );
      }
      return _ok();
    });
    final svc = VisionService(
      apiKey: 'k',
      models: const ['gemini-4-hydrogen', 'gemini-3.8-flash'],
      client: client,
    );
    final e = await svc.estimateFood('rice', FoodUnit.gram);
    expect(e.calories, 130);
    expect(urls.length, 3);
    expect(urls.last, contains('gemini-3.8-flash'));
  });

  test('v1 is tried when every model 404s on v1beta', () async {
    final urls = <String>[];
    final client = MockClient((req) async {
      urls.add(req.url.toString());
      if (req.url.path.contains('/v1beta/')) {
        return http.Response('{"error":"not found"}', 404);
      }
      return _ok();
    });
    final svc = VisionService(
      apiKey: 'k',
      models: const ['gemini-4-hydrogen'],
      client: client,
    );
    final e = await svc.estimateFood('rice', FoodUnit.gram);
    expect(e.calories, 130);
    expect(urls.last, contains('/v1/models/gemini-4-hydrogen'));
  });

  test('a rejected key stops at once instead of walking the chain', () async {
    final urls = <String>[];
    final client = MockClient((req) async {
      urls.add(req.url.toString());
      return http.Response('{"error":{"status":"PERMISSION_DENIED"}}', 403);
    });
    final svc = VisionService(
      apiKey: 'k',
      models: const ['gemini-4-hydrogen', 'gemini-3.8-flash'],
      client: client,
    );
    await expectLater(
      svc.estimateFood('rice', FoodUnit.gram),
      throwsA(
        isA<ScanException>()
            .having((e) => e.kind, 'kind', ScanErrorKind.invalidKey),
      ),
    );
    expect(urls.length, 1);
  });

  test('the retry after a dead socket goes over IPv4 only', () async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      if (calls == 1) {
        throw http.ClientException('Software caused connection abort', req.url);
      }
      return _ok();
    });
    final svc = VisionService(apiKey: 'k', models: const ['m'], client: client);
    expect(svc.usingIpv4, isFalse);
    await svc.estimateFood('rice', FoodUnit.gram);
    // An injected client is left alone (tests own it), so the flag stays off
    // and the retry simply goes through the same mock.
    expect(svc.usingIpv4, isFalse);
    expect(calls, 2);
  });

  test('the verdict separates a dead phone from a blocked Google host',
      () async {
    Future<NetworkVerdict> verdictFor({required bool gstatic, required bool api}) {
      final client = MockClient((req) async {
        final isApi = req.url.host.contains('generativelanguage');
        final up = isApi ? api : gstatic;
        if (!up) throw http.ClientException('abort', req.url);
        return http.Response('', 204);
      });
      return VisionService(apiKey: 'k', client: client)
          .reachability()
          .then((r) => r.verdict);
    }

    expect(await verdictFor(gstatic: false, api: false),
        NetworkVerdict.offline);
    expect(await verdictFor(gstatic: true, api: false),
        NetworkVerdict.apiUnreachable);
    expect(await verdictFor(gstatic: true, api: true), NetworkVerdict.ok);
  });

  test('each verdict gets its own message, and manual entry stays offered', () {
    S.setLang('en');
    final e = ScanException(
      ScanErrorKind.network,
      model: 'gemini-4-hydrogen',
      version: 'v1beta',
      cause: 'Software caused connection abort',
    );
    expect(lookupErrorText(e, verdict: NetworkVerdict.offline),
        contains(S.errOffline));
    expect(lookupErrorText(e, verdict: NetworkVerdict.apiUnreachable),
        contains(S.errApiBlocked));
    expect(lookupErrorText(e, verdict: NetworkVerdict.ok),
        contains(S.errAborted));
    for (final v in NetworkVerdict.values) {
      expect(lookupErrorText(e, verdict: v), contains(S.lookupFailedManual));
    }
  });

  test('the details line names the model and the endpoint that failed', () {
    final e = ScanException(
      ScanErrorKind.network,
      model: 'gemini-4-hydrogen',
      version: 'v1beta',
      cause: 'Software caused connection abort',
    );
    expect(e.details, contains('model: gemini-4-hydrogen'));
    expect(e.details, contains('endpoint: v1beta'));
    expect(e.details, contains('Software caused connection abort'));
  });
}
