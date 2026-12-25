// AgriVision NTB - Groq Key Sheet
// Tempat pengguna mengisi API key Groq miliknya.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_provider.dart';
import '../services/api_client.dart';

Future<void> showGroqKeySheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _GroqKeySheet(),
    );

class _GroqKeySheet extends StatefulWidget {
  const _GroqKeySheet();

  @override
  State<_GroqKeySheet> createState() => _GroqKeySheetState();
}

class _GroqKeySheetState extends State<_GroqKeySheet> {
  final _key = TextEditingController();
  bool _isChecking = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_key.text.trim().isEmpty) {
      setState(() => _error = 'groq.empty'.tr());
      return;
    }
    setState(() {
      _isChecking = true;
      _error = null;
    });
    String? error;
    try {
      await context.read<AppProvider>().saveGroqKey(_key.text);
    } on ApiException catch (exception) {
      error = exception.failure == ApiFailure.invalidKey
          ? 'groq.invalid'.tr()
          : 'groq.check_failed'.tr();
    } on Exception {
      error = 'groq.check_failed'.tr();
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _isChecking = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = context.watch<AppProvider>().hasGroqKey;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'groq.title'.tr(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text('groq.explanation'.tr()),
          const SizedBox(height: 16),
          TextField(
            controller: _key,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: hasKey ? 'groq.replace'.tr() : 'groq.label'.tr(),
              hintText: 'gsk_...',
              errorText: _error,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _isChecking ? null : _save,
            child: Text(
              _isChecking ? 'groq.checking'.tr() : 'common.save'.tr(),
            ),
          ),
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://console.groq.com/keys'),
              mode: LaunchMode.externalApplication,
            ),
            child: Text('groq.get_key'.tr()),
          ),
          if (hasKey)
            TextButton(
              onPressed: () async {
                await context.read<AppProvider>().removeGroqKey();
                if (context.mounted) Navigator.pop(context);
              },
              child: Text('groq.remove'.tr()),
            ),
        ],
      ),
    );
  }
}
