@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/services/groq_service.dart';
import 'package:sahha/services/vision_service.dart';

/// These hit the real endpoints with a dummy key. They are not about the key:
/// they prove the request actually gets there over TLS, so a plain-HTTP-to-443
/// regression fails here instead of on the user's phone.
void main() {
  test('Groq is reached over TLS: a dummy key gets 401, not a Cloudflare 400',
      () async {
    final svc = GroqService(apiKey: 'gsk_dummy_key_for_transport_test');
    await expectLater(
      svc.estimateFood('rice', FoodUnit.gram),
      throwsA(
        isA<ScanException>().having(
          (e) => '${e.kind.name} ${e.statusCode} ${e.rawBody ?? ''}',
          'what came back',
          allOf(
            isNot(contains('plain HTTP request')),
            isNot(contains('timed out')),
          ),
        ),
      ),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('Gemini is reached over TLS on the IPv4 client', () async {
    final svc = VisionService(
      apiKey: 'dummy-key-for-transport-test',
      models: const ['gemini-3.5-flash-lite'],
    );
    await expectLater(
      svc.estimateFood('rice', FoodUnit.gram),
      throwsA(
        isA<ScanException>().having(
          (e) => '${e.kind.name} ${e.statusCode} ${e.rawBody ?? ''}',
          'what came back',
          allOf(
            isNot(contains('plain HTTP request')),
            isNot(contains('timed out')),
          ),
        ),
      ),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));
}
