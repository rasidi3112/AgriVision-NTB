// AgriVision NTB - Consultation Service
// Konsultasi agronomi lewat backend AgriVision.

import '../models/scan_result.dart';
import 'api_client.dart';
import 'groq_service.dart';
import 'offline_advisor.dart';

class ConsultationMessage {
  final bool isUser;
  final String content;

  const ConsultationMessage.user(this.content) : isUser = true;
  const ConsultationMessage.assistant(this.content) : isUser = false;

  Map<String, dynamic> toJson() => {
    'role': isUser ? 'user' : 'assistant',
    'content': content,
  };
}

class ConsultationService {
  ConsultationService({ApiClient? api, GroqService? groq})
    : _api = api ?? ApiClient(),
      _groq = groq ?? GroqService();

  final ApiClient _api;

  /// Used instead of the server when the farmer saved a Groq key.
  final GroqService _groq;

  static const int _maxMessages = 12;
  static const int _maxLength = 6000;
  static const int _maxReference = 4000;
  static const Set<String> _languages = {'id', 'en', 'sas', 'smw', 'mbj'};

  /// Sends the conversation, newest message last. Throws [ApiException].
  Future<String> ask(
    List<ConsultationMessage> conversation, {
    required String language,
    ScanResult? scan,
  }) async {
    final start = conversation.length > _maxMessages
        ? conversation.length - _maxMessages
        : 0;
    // Without a reference the model fills gaps with invented varieties and doses.
    var reference = OfflineAdvisor.answer(
      conversation.last.content,
      scanned: scan?.detectedDisease,
    );
    if (reference != null && reference.length > _maxReference) {
      reference = reference.substring(0, _maxReference);
    }

    final request = <String, dynamic>{
      'messages': [
        for (final message in conversation.sublist(start))
          {
            ...message.toJson(),
            'content': message.content.length > _maxLength
                ? message.content.substring(0, _maxLength)
                : message.content,
          },
      ],
      'language': _languages.contains(language) ? language : 'id',
      if (reference != null) 'reference': reference,
      if (scan != null)
        'scan': {
          'plant': scan.plantType,
          'disease': scan.detectedDisease?.nameIndonesia,
          if (!scan.isPending) 'confidence': scan.confidenceScore.clamp(0, 100),
          if (scan.hasSeverity)
            'severity': scan.severityPercentage.clamp(0, 100),
        },
    };
    if (await _groq.isConfigured) {
      return plainText(await _groq.consult(request));
    }

    final body = await _api.postJson(
      '/api/v1/consult',
      request,
      timeout: ApiClient.aiTimeout,
    );

    final answer = body['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw const ApiException(ApiFailure.serviceError);
    }
    return plainText(answer);
  }

  /// Removes Markdown marks. The chat shows plain text and the voice output would
  /// read the marks aloud.
  static String plainText(String text) => text
      .replaceAll(RegExp(r'\*\*|__|`'), '')
      .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
      .replaceAllMapped(
        RegExp(r'^(\s*)[-*]\s+', multiLine: true),
        (match) => '${match[1]}• ',
      )
      .replaceAllMapped(RegExp(r'\*([^*\n]+)\*'), (match) => match[1]!)
      .replaceAll(RegExp(r'[ \t]+$', multiLine: true), '')
      .trim();
}
