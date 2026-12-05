import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models/ai_result.dart';
import '../services/voice_service.dart';

class ResultScreen extends StatefulWidget {
  final AiResult result;
  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final VoiceService _voice = VoiceService();

  @override
  void initState() {
    super.initState();
    // Нәтиже ашылған бойда дауыстап оқылады
    WidgetsBinding.instance.addPostFrameCallback((_) => _voice.speakResult(widget.result));
  }

  @override
  void dispose() {
    _voice.stop();
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final contrast = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(L.t('result'))),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.auto_awesome, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(result.result, style: const TextStyle(fontSize: 21, height: 1.5)),
                    if (result.warning != null && result.warning!.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: contrast ? const Color(0xFFE5243B) : const Color(0xFFFFF4DD),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('${L.t('warning')}: ${result.warning}',
                            style: const TextStyle(fontSize: 15)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _voice.speakResult(result),
              icon: const Icon(Icons.volume_up),
              label: Text(L.t('speak')),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
                textStyle: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(L.t('home')),
            ),
          ],
        ),
      ),
    );
  }
}
