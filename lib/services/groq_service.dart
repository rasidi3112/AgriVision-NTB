// AgriVision NTB - Groq Service
// Memanggil Groq langsung dari HP dengan kunci milik pengguna, tanpa server.
//
// Kunci disimpan di penyimpanan aman HP (Keystore atau Keychain). Kunci tidak
// pernah ditulis di kode atau di dalam APK, karena isi APK dapat dibaca siapa
// saja. backend/app/vision.py melakukan hal yang sama untuk pemakaian bersama.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../models/disease.dart';
import '../models/leaf_prediction.dart';
import 'api_client.dart';

class GroqService {
  GroqService({http.Client? httpClient, FlutterSecureStorage? storage})
    : _http = httpClient ?? http.Client(),
      _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final http.Client _http;
  final FlutterSecureStorage _storage;

  // Change these at build time when Groq retires a model, for example
  // --dart-define=GROQ_VISION_MODEL=name
  static const String visionModel = String.fromEnvironment(
    'GROQ_VISION_MODEL',
    defaultValue: 'qwen/qwen3.8-27b',
  );
  static const String chatModel = String.fromEnvironment(
    'GROQ_CHAT_MODEL',
    defaultValue: 'openai/gpt-oss-120b',
  );

  static const String _endpoint = 'https://api.groq.com/openai/v1';
  static const String _storageKey = 'groq_api_key';
  static const Duration _timeout = Duration(seconds: 45);

  /// The model says how sure it is in words. The numbers only order them.
  static const Map<String, double> _certainty = {
    'low': 0.4,
    'medium': 0.7,
    'high': 0.9,
  };

  Future<String?> _readKey() async {
    try {
      final key = (await _storage.read(key: _storageKey))?.trim();
      return key == null || key.isEmpty ? null : key;
    } on Object catch (error) {
      // An unreadable key (a phone restored from a backup) equals no key.
      debugPrint('GroqService: key not readable (${error.runtimeType})');
      return null;
    }
  }

  Future<bool> get isConfigured async => await _readKey() != null;

  Future<void> saveKey(String key) =>
      _storage.write(key: _storageKey, value: key.trim());

  Future<void> removeKey() => _storage.delete(key: _storageKey);

  /// Checks a key without using up a request for a model.
  Future<void> verify(String key) => _request(
    () => _http.get(
      Uri.parse('$_endpoint/models'),
      headers: {'Authorization': 'Bearer ${key.trim()}'},
    ),
  );

  /// Gives at most one prediction. No prediction means "not clear".
  Future<LeafAssessment> classify(Uint8List photo, String plant) async {
    final image = await compute(preparePhoto, photo);
    if (image == null) throw const ApiException(ApiFailure.rejected);
    final diseases = candidates(plant);
    final prompts = await _prompts();

    final answer = await _complete({
      'model': visionModel,
      'messages': [
        {
          'role': 'user',
          'content': [
            {
              'type': 'text',
              'text': (prompts['diagnosis'] as String)
                  .replaceAll('{plant}', plant)
                  .replaceAll(
                    '{diseases}',
                    [
                      for (final d in diseases)
                        '- ${d.id}: ${d.name} (${d.nameIndonesia})',
                    ].join('\n'),
                  ),
            },
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:image/jpeg;base64,${base64Encode(image)}',
              },
            },
          ],
        },
      ],
      'temperature': 0.1,
      'max_completion_tokens': 300,
      'reasoning_effort': 'none',
      'response_format': {
        'type': 'json_schema',
        'json_schema': {
          'name': 'leaf_diagnosis',
          'strict': true,
          'schema': {
            'type': 'object',
            'properties': {
              'visible_symptoms': {'type': 'string'},
              'leaf_closeup': {'type': 'boolean'},
              'diagnosis': {
                'type': 'string',
                'enum': [for (final d in diseases) d.id, 'healthy', 'unknown'],
              },
              'certainty': {'type': 'string', 'enum': _certainty.keys.toList()},
            },
            'required': [
              'visible_symptoms',
              'leaf_closeup',
              'diagnosis',
              'certainty',
            ],
            'additionalProperties': false,
          },
        },
      },
    });

    final Object? result;
    try {
      result = json.decode(answer);
    } on FormatException {
      throw const ApiException(ApiFailure.serviceError);
    }
    final diagnosis = result is Map ? result['diagnosis'] : null;
    final probability = result is Map ? _certainty[result['certainty']] : null;
    if (diagnosis is! String || probability == null) {
      throw const ApiException(ApiFailure.serviceError);
    }
    final isCloseup = (result as Map)['leaf_closeup'] == true;
    if (diagnosis == 'unknown') {
      return LeafAssessment(predictions: const [], isLeafCloseup: isCloseup);
    }
    if (diagnosis != 'healthy' && !diseases.any((d) => d.id == diagnosis)) {
      throw const ApiException(ApiFailure.serviceError);
    }
    return LeafAssessment(
      predictions: [Prediction(tag: diagnosis, probability: probability)],
      isLeafCloseup: isCloseup,
    );
  }

  /// [request] has the same form as the body of /api/v1/consult.
  Future<String> consult(Map<String, dynamic> request) async {
    final prompts = await _prompts();
    final languages = prompts['languages'] as Map<String, dynamic>;
    final system = StringBuffer(
      (prompts['consultation'] as String).replaceAll(
        '{language}',
        languages[request['language']] as String,
      ),
    );
    final scan = request['scan'] as Map<String, dynamic>?;
    if (scan != null) {
      system
        ..writeln('\nHasil scan petani:')
        ..writeln('- Tanaman: ${scan['plant']}')
        ..writeln('- Dugaan penyakit: ${scan['disease'] ?? 'belum diketahui'}');
      final confidence = scan['confidence'] as num?;
      if (confidence != null) {
        system.writeln(
          '- Keyakinan dugaan: ${confidence.toStringAsFixed(0)} dari 100',
        );
      }
      final severity = scan['severity'] as num?;
      if (severity != null) {
        system.writeln(
          '- Bagian daun bergejala: '
          '${severity.toStringAsFixed(0)}%',
        );
      }
    }
    final reference = request['reference'] as String?;
    if (reference != null) {
      system.write(
        (prompts['reference'] as String).replaceAll('{reference}', reference),
      );
    }
    return _complete({
      'model': chatModel,
      'messages': [
        {'role': 'system', 'content': system.toString()},
        ...request['messages'] as List,
      ],
      'temperature': 0.4,
      'max_completion_tokens': 2000,
      'reasoning_effort': 'low',
      'include_reasoning': false,
    });
  }

  /// The diseases of a crop, or every disease when the crop is not known.
  static List<Disease> candidates(String plant) {
    final wanted = plant.trim().toLowerCase();
    final matches = [
      for (final disease in Disease.commonDiseases)
        if (disease.affectedPlants.any((p) => p.toLowerCase() == wanted))
          disease,
    ];
    return matches.isEmpty ? Disease.commonDiseases : matches;
  }

  static Future<Map<String, dynamic>> _prompts() async =>
      json.decode(await rootBundle.loadString('assets/ai/prompts.json'))
          as Map<String, dynamic>;

  Future<String> _complete(Map<String, dynamic> body) async {
    final key = await _readKey();
    if (key == null) throw const ApiException(ApiFailure.notConfigured);
    final response = await _request(
      () => _http.post(
        Uri.parse('$_endpoint/chat/completions'),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      ),
    );
    try {
      final data = json.decode(utf8.decode(response.bodyBytes)) as Map;
      final message = ((data['choices'] as List).first as Map)['message'];
      final content = (message as Map)['content'] as String;
      if (content.trim().isNotEmpty) return content.trim();
    } on Object {
      // Falls through to the error below.
    }
    throw const ApiException(ApiFailure.serviceError);
  }

  /// The free plan allows about two photos per minute. Groq then says how long to
  /// wait, so a short pause is waited out instead of failing the scan.
  Future<http.Response> _request(Future<http.Response> Function() send) async {
    http.Response response;
    try {
      response = await send().timeout(_timeout);
      for (var i = 0; i < 2 && response.statusCode == 429; i++) {
        final wait = double.tryParse(response.headers['retry-after'] ?? '');
        if (wait == null || !wait.isFinite || wait < 0 || wait > 30) break;
        await Future<void>.delayed(
          Duration(milliseconds: (wait * 1000).ceil()),
        );
        response = await send().timeout(_timeout);
      }
    } on TimeoutException {
      throw const ApiException(ApiFailure.unreachable);
    } on SocketException {
      throw const ApiException(ApiFailure.unreachable);
    } on http.ClientException {
      throw const ApiException(ApiFailure.unreachable);
    }
    final code = response.statusCode;
    if (code == 200) return response;
    throw ApiException(switch (code) {
      401 || 403 => ApiFailure.invalidKey,
      429 => ApiFailure.rateLimited,
      >= 400 && < 500 => ApiFailure.rejected,
      _ => ApiFailure.serviceError,
    }, statusCode: code);
  }
}

/// Shrinks a photo to 1024 pixels. A new JPEG without metadata also keeps the GPS
/// position of the photo on the phone. Returns null for an unreadable file.
Uint8List? preparePhoto(Uint8List photo) {
  try {
    final decoded = img.decodeImage(photo);
    if (decoded == null) return null;
    var image = img.bakeOrientation(decoded);
    if (image.width > 1024 || image.height > 1024) {
      image = image.width >= image.height
          ? img.copyResize(
              image,
              width: 1024,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              image,
              height: 1024,
              interpolation: img.Interpolation.average,
            );
    }
    image.exif = img.ExifData();
    return img.encodeJpg(image, quality: 88);
  } on Object {
    return null;
  }
}
