import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n.dart';
import '../screens/settings_screen.dart';
import '../services/settings_service.dart';
import '../services/sos_service.dart';
import '../services/voice_service.dart';

/// SOS батырмасы басылғанда: орынды анықтап, хабарламаны көрсетеді.
/// Хабарлама автоматты жіберілмейді — адам SMS / WhatsApp / қоңырауды өзі таңдайды.
Future<void> showSos(BuildContext context, {String? lastSeen, VoiceService? voice}) async {
  HapticFeedback.heavyImpact();
  final phone = AppSettings.instance.sosPhone.trim();
  if (phone.isEmpty) {
    voice?.speak(L.t('sosNoPhone'));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.t('sosNoPhone'))));
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
    return;
  }
  voice?.speak(L.t('sosLocating'));
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1A1A),
    builder: (ctx) => _SosSheet(phone: phone, lastSeen: lastSeen),
  );
}

class _SosSheet extends StatefulWidget {
  final String phone;
  final String? lastSeen;
  const _SosSheet({required this.phone, this.lastSeen});

  @override
  State<_SosSheet> createState() => _SosSheetState();
}

class _SosSheetState extends State<_SosSheet> {
  String? _text;
  bool _noLoc = false;

  @override
  void initState() {
    super.initState();
    SosService.position().then((pos) {
      if (!mounted) return;
      setState(() {
        _noLoc = pos == null;
        _text = SosService.message(pos, widget.lastSeen);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFE5243B);
    Widget btn(String label, IconData icon, Future<void> Function() go, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SizedBox(
            width: double.infinity,
            height: 62,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primary ? red : const Color(0xFF333333),
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              onPressed: _text == null ? null : () async { await go(); if (context.mounted) Navigator.pop(context); },
              icon: Icon(icon),
              label: Text(label),
            ),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('🆘 ${L.t('sosTitle')}',
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (_text == null)
              Column(children: [
                const CircularProgressIndicator(color: red),
                const SizedBox(height: 10),
                Text(L.t('sosLocating'), style: const TextStyle(color: Colors.white70)),
              ])
            else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(12)),
                child: Text(_text!, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4)),
              ),
              if (_noLoc) Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(L.t('sosNoLoc'), style: const TextStyle(color: Colors.orangeAccent)),
              ),
              Text('→ ${widget.phone}', style: const TextStyle(color: Colors.white70, height: 2)),
            ],
            btn(L.t('sosSms'), Icons.sms, () => SosService.sms(widget.phone, _text!), primary: true),
            btn(L.t('sosWa'), Icons.chat, () => SosService.whatsapp(widget.phone, _text!)),
            btn(L.t('sosCall'), Icons.call, () => SosService.call(widget.phone)),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(L.t('cancel'), style: const TextStyle(color: Colors.white70, fontSize: 17)),
            ),
          ],
        ),
      ),
    );
  }
}
