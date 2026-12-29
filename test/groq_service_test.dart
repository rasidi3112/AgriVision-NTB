import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:agrivision_ntb/models/disease.dart';
import 'package:agrivision_ntb/services/api_client.dart';
import 'package:agrivision_ntb/services/consultation_service.dart';
import 'package:agrivision_ntb/services/groq_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;

import 'helpers.dart';

http.Response answer(Object content) => jsonResponse({
  'choices': [
    {
      'message': {
        'content': content is String ? content : json.encode(content),
      },
    },
  ],
});

Matcher failsWith(ApiFailure failure) =>
    throwsA(isA<ApiException>().having((e) => e.failure, 'failure', failure));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<http.Request> sent;
  GroqService service(http.Response reply) => GroqService(
    httpClient: MockClient((request) async {
      sent.add(request);
      return reply;
    }),
  );
  Map<String, dynamic> body() =>
      json.decode(sent.last.body) as Map<String, dynamic>;

  setUp(() {
    sent = [];
    FlutterSecureStorage.setMockInitialValues({'groq_api_key': 'gsk-test'});
  });

  test('asks about the crop in the photo and reads the diagnosis', () async {
    final result = await service(
      answer({
        'visible_symptoms': 'bercak',
        'diagnosis': 'rice_blast',
        'certainty': 'medium',
      }),
    ).classify(leafImage(), 'Padi');
    expect(
      (result.predictions.single.tag, result.predictions.single.probability),
      ('rice_blast', 0.7),
    );
    expect(sent.single.headers['Authorization'], 'Bearer gsk-test');

    final schema = body()['response_format']['json_schema']['schema'];
    final options = schema['properties']['diagnosis']['enum'] as List;
    expect(options, containsAll(['rice_blast', 'healthy', 'unknown']));
    expect(options, isNot(contains('chili_anthracnose')));
    final text = body()['messages'][0]['content'][0]['text'] as String;
    expect(text, contains('the crop is: Padi'));
    expect(text, isNot(contains('{')));
  });

  test('"unknown" gives no prediction', () async {
    final result = await service(
      answer({'diagnosis': 'unknown', 'certainty': 'low'}),
    ).classify(leafImage(), 'Padi');
    expect(result.predictions, isEmpty);
  });

  test('waits when Groq asks for a short pause', () async {
    final replies = [
      http.Response('{}', 429, headers: {'retry-after': '0.01'}),
      answer({
        'diagnosis': 'healthy',
        'certainty': 'high',
        'leaf_closeup': false,
      }),
    ];
    final groq = GroqService(
      httpClient: MockClient((_) async => replies.removeAt(0)),
    );
    final result = await groq.classify(leafImage(), 'Padi');
    expect(result.predictions.single.tag, 'healthy');
    expect(result.isLeafCloseup, isFalse);
  });

  test('does not retry invalid retry-after values', () async {
    for (final retryAfter in ['-1', 'NaN', 'Infinity', '31']) {
      sent.clear();
      await expectLater(
        service(
          http.Response('{}', 429, headers: {'retry-after': retryAfter}),
        ).classify(leafImage(), 'Padi'),
        failsWith(ApiFailure.rateLimited),
      );
      expect(sent, hasLength(1), reason: retryAfter);
    }
  });

  test('refuses a disease that was not offered, or a free text', () {
    for (final reply in [
      answer({'diagnosis': 'chili_anthracnose', 'certainty': 'high'}),
      answer('Sepertinya blas.'),
    ]) {
      expect(
        service(reply).classify(leafImage(), 'Padi'),
        failsWith(ApiFailure.serviceError),
      );
    }
  });

  test('explains a wrong key, a full quota and a missing key', () async {
    final photo = leafImage();
    await expectLater(
      service(http.Response('{}', 401)).verify('x'),
      failsWith(ApiFailure.invalidKey),
    );
    await expectLater(
      service(http.Response('{}', 429)).classify(photo, 'Padi'),
      failsWith(ApiFailure.rateLimited),
    );
    FlutterSecureStorage.setMockInitialValues({});
    sent.clear();
    await expectLater(
      service(answer('x')).classify(photo, 'Padi'),
      failsWith(ApiFailure.notConfigured),
    );
    expect(sent, isEmpty);
  });

  test('consultation goes directly to Groq when a key is saved', () async {
    final consultation = ConsultationService(
      api: fakeApi((_) async => fail('the server must not be used')),
      groq: service(answer('Jaga sanitasi.')),
    );
    final reply = await consultation.ask(
      const [ConsultationMessage.user('Bagaimana mengatasinya?')],
      language: 'sas',
      scan: scanResult(),
    );
    expect(reply, 'Jaga sanitasi.');
    final messages = body()['messages'] as List;
    expect(messages, hasLength(2));
    expect(
      messages.first['content'],
      allOf(
        contains('Sasak'),
        contains('Pyricularia'),
        contains('Keyakinan dugaan: 90 dari 100'),
      ),
    );
  });

  test('Markdown marks are removed from an answer', () {
    expect(
      ConsultationService.plainText(
        '## Langkah\n1. **Sanitasi**  \n   - Cabut *Pyricularia*\n* Jaga jarak 2*3 m',
      ),
      'Langkah\n1. Sanitasi\n   • Cabut Pyricularia\n• Jaga jarak 2*3 m',
    );
  });

  test('the photo is shrunk and keeps no GPS position', () {
    final large = img.Image(width: 2000, height: 1000);
    large.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('S');
    final original = img.encodeJpg(large);
    expect(latin1.decode(original), contains('Exif'));
    final prepared = preparePhoto(original)!;
    expect(latin1.decode(prepared), isNot(contains('Exif')));
    final image = img.decodeJpg(prepared)!;
    expect((image.width, image.height), (1024, 512));
    expect(preparePhoto(Uint8List.fromList([1, 2])), isNull);
  });

  test('app and backend share the same prompts and diseases', () {
    expect(
      File('backend/app/prompts.json').readAsStringSync(),
      File('assets/ai/prompts.json').readAsStringSync(),
    );
    // Run with --dart-define=UPDATE=true after changing the encyclopedia.
    final file = File('backend/app/diseases.json');
    final expected =
        '${const JsonEncoder.withIndent(' ').convert([
          for (final d in Disease.commonDiseases) {'id': d.id, 'name': d.name, 'name_id': d.nameIndonesia, 'plants': d.affectedPlants},
        ])}\n';
    if (const bool.fromEnvironment('UPDATE')) file.writeAsStringSync(expected);
    expect(file.readAsStringSync(), expected);
  });
}
