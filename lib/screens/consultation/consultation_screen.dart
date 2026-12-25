// AgriVision NTB - AI Consultation Screen
// Layar konsultasi dengan AI Agronomist

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../services/voice_output_service.dart';
import '../../config/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../models/scan_result.dart';
import '../../services/api_client.dart';
import '../../services/consultation_service.dart';
import '../../services/offline_advisor.dart';
import '../../widgets/common_widgets.dart';
import '../../models/treatment_schedule.dart';

class ConsultationScreen extends StatefulWidget {
  const ConsultationScreen({super.key});

  @override
  State<ConsultationScreen> createState() => _ConsultationScreenState();
}

class _ConsultationScreenState extends State<ConsultationScreen> {
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ConsultationService _service = ConsultationService();

  /// What was really said. Welcome and error texts are not part of it.
  final List<ConsultationMessage> _conversation = [];
  ScanResult? _scan;

  // Voice Chat
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  late String _selectedLanguage = context.locale.languageCode;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_messages.isEmpty) _initializeConsultation();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    _speech.cancel();
    super.dispose();
  }

  void _initializeConsultation() {
    final scan = context.read<AppProvider>().currentScanResult;
    final disease = scan?.detectedDisease;
    if (scan != null && disease != null) _scan = scan;

    _messages.add(
      ChatMessage(
        content: disease == null
            ? 'consultation.welcome'.tr()
            : (scan!.hasSeverity
                      ? 'consultation.welcome_scan'
                      : 'consultation.welcome_scan_short')
                  .tr(
                    namedArgs: {
                      'plant': scan.plantType,
                      'disease': disease.nameIndonesia,
                      'severity': scan.severityPercentage.toStringAsFixed(0),
                    },
                  ),
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );

    if (disease != null) {
      final question = 'consultation.first_question'.tr(
        namedArgs: {'plant': scan!.plantType, 'disease': disease.nameIndonesia},
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ask(question);
      });
    }
  }

  void _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          debugPrint('Speech status: $status');
          if (mounted && (status == 'notListening' || status == 'done')) {
            setState(() => _isListening = false);
          }
        },
        onError: (errorNotification) {
          debugPrint('Speech error: $errorNotification');
          if (mounted) setState(() => _isListening = false);
        },
      );
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error initializing speech: $e');
    }
  }

  void _listen() async {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fitur suara tidak tersedia di perangkat ini'),
        ),
      );
      return;
    }

    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
    } else {
      setState(() => _isListening = true);

      // Determine locale based on app language
      // For local languages (sas, mbj, smw), we fallback to Indonesian (id-ID)
      // because standard STT engines don't support them yet.
      String localeId = 'id-ID';
      if (_selectedLanguage == 'en') {
        localeId = 'en-US';
      }

      // If user selected a local language, we can try to prompt them
      // or just use Indonesian which is widely understood

      _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _questionController.text = result.recognizedWords;
            // If final result, send it automatically if desired,
            // or let user press send. For now, let's keep it in the text field.
            if (result.finalResult) {
              _isListening = false;
            }
          });
        },
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 5),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: stt.ListenMode.dictation,
        ),
      );
    }
  }

  Future<void> _sendMessage() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _isLoading) return;
    _questionController.clear();
    await _ask(question);
  }

  Future<void> _ask(String question) async {
    if (_isLoading) return;
    _conversation.add(ConsultationMessage.user(question));
    setState(() {
      _messages.add(
        ChatMessage(content: question, isUser: true, timestamp: DateTime.now()),
      );
      _isLoading = true;
    });
    _scrollToBottom();

    String? answer;
    ApiFailure? failure;
    try {
      answer = await _service.ask(
        _conversation,
        language: _selectedLanguage,
        scan: _scan,
      );
    } on ApiException catch (error) {
      failure = error.failure;
    }
    if (!mounted) return;

    if (answer != null) {
      final isFirstAnswer = _conversation.length == 1;
      _conversation.add(ConsultationMessage.assistant(answer));
      if (isFirstAnswer && _scan != null) {
        context.read<AppProvider>().updateScanResultWithAIResponse(
          _scan!.id,
          answer,
        );
      }
    } else {
      // Keep user and assistant turns alternating in the next request.
      _conversation.removeLast();
    }

    setState(() {
      _messages.add(
        ChatMessage(
          content: answer ?? _offlineAnswer(question, failure!),
          isUser: false,
          timestamp: DateTime.now(),
          isError: answer == null,
        ),
      );
      _isLoading = false;
    });
    _scrollToBottom();
  }

  /// Says why the assistant did not answer, then helps with what the phone
  /// already knows.
  String _offlineAnswer(String question, ApiFailure failure) {
    final String reason;
    switch (failure) {
      case ApiFailure.unreachable:
        reason = 'consultation.error_unreachable'.tr();
      case ApiFailure.rateLimited:
        reason = 'consultation.error_rate_limited'.tr();
      case ApiFailure.notConfigured:
        reason = 'consultation.error_not_configured'.tr();
      case ApiFailure.invalidKey:
        reason = 'consultation.error_invalid_key'.tr();
      case ApiFailure.rejected:
      case ApiFailure.serviceError:
        reason = 'consultation.error_service'.tr();
    }
    final local = OfflineAdvisor.answer(
      question,
      scanned: _scan?.detectedDisease,
    );
    final advice = local == null
        ? 'consultation.offline_general'.tr()
        : '${'consultation.from_encyclopedia'.tr()}\n\n$local';
    return '$reason\n\n$advice';
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _createTreatmentSchedule() {
    final provider = Provider.of<AppProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TreatmentScheduleSheet(
        onScheduleCreated: (schedule) {
          provider.addTreatmentSchedule(schedule);
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('common.success_schedule'.tr()),
              backgroundColor: AppTheme.successGreen,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('consultation.title'.tr()),
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        actions: [
          // Language selector
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            onSelected: (value) {
              setState(() {
                _selectedLanguage = value;
              });
            },
            itemBuilder: (context) => [
              for (final (code, key) in const [
                ('id', 'indonesian'),
                ('en', 'english'),
                ('sas', 'sasak'),
                ('smw', 'samawa'),
                ('mbj', 'mbojo'),
              ])
                CheckedPopupMenuItem(
                  value: code,
                  checked: _selectedLanguage == code,
                  child: Text('language.$key'.tr()),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Connectivity banner
          Consumer<AppProvider>(
            builder: (context, provider, child) {
              if (!provider.isOnline) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  color: AppTheme.warningOrange,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'consultation.offline_mode'.tr(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // Chat messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isLoading) {
                  return _buildTypingIndicator();
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Quick actions
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickAction(
                    '💊 ${'consultation.medicine_recommendation'.tr()}',
                    () => _sendQuickQuestion(
                      'consultation.quick_ask_medicine'.tr(),
                    ),
                  ),
                  _buildQuickAction(
                    'consultation.spray_schedule'.tr(),
                    () => _sendQuickQuestion(
                      'consultation.quick_ask_schedule'.tr(),
                    ),
                  ),
                  _buildQuickAction(
                    'consultation.organic_alternative'.tr(),
                    () => _sendQuickQuestion(
                      'consultation.quick_ask_organic'.tr(),
                    ),
                  ),
                  _buildQuickAction(
                    'consultation.create_schedule'.tr(),
                    _createTreatmentSchedule,
                  ),
                ],
              ),
            ),
          ),

          // Input area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(12),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: _isListening
                        ? Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Colors.red.withAlpha(20),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.red.withAlpha(50),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Mendengarkan...',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn(duration: 300.ms)
                        : TextField(
                            controller: _questionController,
                            decoration: InputDecoration(
                              hintText: 'consultation.placeholder'.tr(),
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                            ),
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                          ),
                  ),
                  const SizedBox(width: 8),

                  // Voice Button
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    child: _speechAvailable
                        ? GestureDetector(
                            onTap: _listen,
                            onLongPress: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Voice Input Active ($_selectedLanguage)',
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _isListening
                                    ? Colors.red
                                    : AppTheme.secondaryGreen,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (_isListening
                                                ? Colors.red
                                                : AppTheme.secondaryGreen)
                                            .withAlpha(100),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isListening ? Icons.stop : Icons.mic,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  const SizedBox(width: 8),

                  // Send Button
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? AppTheme.primaryGreen
                        : message.isError
                        ? AppTheme.dangerRed.withAlpha(20)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(message.isUser ? 20 : 4),
                      bottomRight: Radius.circular(message.isUser ? 4 : 20),
                    ),
                    border: message.isError
                        ? Border.all(color: AppTheme.dangerRed.withAlpha(50))
                        : null,
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.black87,
                      height: 1.5,
                    ),
                  ),
                ),
                if (!message.isUser)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: GestureDetector(
                      onTap: () {
                        VoiceOutputService()
                            .setLanguage(_selectedLanguage)
                            .then((_) {
                              VoiceOutputService().speak(
                                message.content,
                                ignoreEnabledState: true,
                              );
                            });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              size: 16,
                              color: AppTheme.primaryGreen,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'voice.speak_button'.tr(),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 12),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.person, color: Colors.grey, size: 20),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1);
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDot(0),
                const SizedBox(width: 4),
                _buildDot(1),
                const SizedBox(width: 4),
                _buildDot(2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withAlpha(150),
            shape: BoxShape.circle,
          ),
        )
        .animate(onPlay: (controller) => controller.repeat())
        .fadeIn(
          delay: Duration(milliseconds: index * 200),
          duration: 400.ms,
        )
        .then()
        .fadeOut(delay: 400.ms, duration: 400.ms);
  }

  Widget _buildQuickAction(String text, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withAlpha(20),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.primaryGreen.withAlpha(50)),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  void _sendQuickQuestion(String question) {
    _questionController.text = question;
    _sendMessage();
  }
}

class ChatMessage {
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;

  ChatMessage({
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.isError = false,
  });
}

class _TreatmentScheduleSheet extends StatefulWidget {
  final Function(TreatmentSchedule) onScheduleCreated;

  const _TreatmentScheduleSheet({required this.onScheduleCreated});

  @override
  State<_TreatmentScheduleSheet> createState() =>
      _TreatmentScheduleSheetState();
}

class _TreatmentScheduleSheetState extends State<_TreatmentScheduleSheet> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'pestisida';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  final List<Map<String, String>> _treatmentTypes = [
    {'value': 'pestisida', 'label': 'Pestisida'},
    {'value': 'fungisida', 'label': '🍄 Fungisida'},
    {'value': 'pupuk', 'label': 'Pupuk'},
    {'value': 'organik', 'label': 'Organik'},
    {'value': 'penyiraman', 'label': '💧 Penyiraman'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'consultation.create_schedule'.tr(),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),

            // Treatment name
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'calendar.treatment_name'.tr(),
                hintText: 'calendar.hint_name'.tr(),
              ),
            ),
            const SizedBox(height: 16),

            // Treatment type
            DropdownButtonFormField<String>(
              value: _selectedType,
              decoration: InputDecoration(
                labelText: 'calendar.treatment_type'.tr(),
              ),
              items: _treatmentTypes
                  .map(
                    (type) => DropdownMenuItem(
                      value: type['value'],
                      child: Text(type['label']!),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedType = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // Dosage
            TextField(
              controller: _dosageController,
              decoration: InputDecoration(
                labelText: 'pesticide_section.dosage'.tr(),
                hintText: 'calendar.hint_dosage'.tr(),
              ),
            ),
            const SizedBox(height: 16),

            // Date picker
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('common.date'.tr()),
              subtitle: Text(
                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                ),
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() {
                    _selectedDate = date;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'calendar.notes'.tr(),
                hintText: 'calendar.notes_hint'.tr(),
              ),
            ),
            const SizedBox(height: 24),

            // Create button
            GradientButton(
              text: 'consultation.create_schedule'.tr(),
              onPressed: () {
                if (_nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${'calendar.treatment_name'.tr()} ${'common.required'.tr()}',
                      ),
                    ),
                  );
                  return;
                }

                final schedule = TreatmentSchedule(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  scanResultId: '',
                  treatmentName: _nameController.text,
                  treatmentType: _selectedType,
                  description: _descriptionController.text,
                  dosage: _dosageController.text,
                  scheduledDate: _selectedDate,
                );

                widget.onScheduleCreated(schedule);
              },
            ),
          ],
        ),
      ),
    );
  }
}
