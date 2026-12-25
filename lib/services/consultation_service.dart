// AgriVision NTB - Consultation Service
// Konsultasi agronomi lewat backend AgriVision.

import '../models/scan_result.dart';
import 'api_client.dart';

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
  ConsultationService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  static const int _maxMessages = 12;
  static const int _maxLength = 6000;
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
    final body = await _api.postJson('/api/v1/consult', {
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
      if (scan != null)
        'scan': {
          'plant': scan.plantType,
          'disease': scan.detectedDisease?.nameIndonesia,
          if (!scan.isPending) 'confidence': scan.confidenceScore.clamp(0, 100),
          'severity': scan.severityPercentage.clamp(0, 100),
        },
    }, timeout: ApiClient.aiTimeout);

    final answer = body['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw const ApiException(ApiFailure.serviceError);
    }
    return answer;
  }
}
