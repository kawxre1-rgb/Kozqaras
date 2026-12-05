import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n.dart';
import '../services/settings_service.dart';
import '../services/api_service.dart';

/// Баптаулар: тіл, қаріп өлшемі, шрифт, контраст, дауыс, SOS нөмірі, аллергендер, сервер.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final s = AppSettings.instance;
  late final _phone = TextEditingController(text: s.sosPhone);
  late final _allergens = TextEditingController(text: s.allergens);
  late final _server = TextEditingController(text: s.serverUrl);

  bool _checking = false;
  String? _checkMsg;

  Future<void> _check() async {
    s.update((x) => x.serverUrl = _server.text.trim());
    setState(() {
      _checking = true;
      _checkMsg = null;
    });
    final err = await ApiService().health();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checkMsg = err == null ? L.t('connOk') : '${L.t('connFail')} $err';
    });
  }

  static const fonts = ['system', 'Noto Sans', 'PT Sans', 'Noto Serif'];

  @override
  void dispose() {
    _phone.dispose();
    _allergens.dispose();
    _server.dispose();
    super.dispose();
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(L.t('settings'), style: const TextStyle(fontWeight: FontWeight.w800))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            children: [
              // --- Тіл ---
              _title(L.t('language')),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'kk', label: Text('Қазақша')),
                  ButtonSegment(value: 'ru', label: Text('Русский')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {s.language},
                onSelectionChanged: (v) => s.update((x) => x.language = v.first),
              ),

              // --- Қаріп өлшемі ---
              _title('${L.t('textSize')}: ${(s.textScale * 100).round()}%'),
              Row(children: [
                IconButton.filledTonal(
                  tooltip: 'A−',
                  onPressed: () => s.update((x) => x.textScale -= 0.1),
                  icon: const Icon(Icons.text_decrease),
                ),
                Expanded(
                  child: Slider(
                    value: s.textScale,
                    min: 0.9, max: 2.0, divisions: 11,
                    label: '${(s.textScale * 100).round()}%',
                    onChanged: (v) => s.update((x) => x.textScale = v),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'A+',
                  onPressed: () => s.update((x) => x.textScale += 0.1),
                  icon: const Icon(Icons.text_increase),
                ),
              ]),

              // --- Шрифт ---
              _title(L.t('font')),
              ...fonts.map((f) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: s.fontFamily == f,
                    leading: Icon(s.fontFamily == f ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                    onTap: () => s.update((x) => x.fontFamily = f),
                    title: Text(
                      f == 'system' ? L.t('fontSystem') : f,
                      style: f == 'system' ? null : GoogleFonts.getFont(f, fontSize: 18),
                    ),
                  )),
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(L.t('preview'), style: const TextStyle(fontSize: 18)),
              ),

              // --- Контраст ---
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(L.t('contrast'), style: const TextStyle(fontWeight: FontWeight.w700)),
                value: s.highContrast,
                onChanged: (v) => s.update((x) => x.highContrast = v),
              ),

              // --- Дауыс ---
              _title('${L.t('speechSpeed')}: ${s.speechSpeed.toStringAsFixed(1)}×'),
              Slider(
                value: s.speechSpeed, min: 0.7, max: 1.6, divisions: 9,
                label: '${s.speechSpeed.toStringAsFixed(1)}×',
                onChanged: (v) => s.update((x) => x.speechSpeed = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(L.t('aiVoice'), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(L.t('aiVoiceSub')),
                value: s.aiVoice,
                onChanged: (v) => s.update((x) => x.aiVoice = v),
              ),

              // --- SOS ---
              _title(L.t('sosPhone')),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '+7 701 123 45 67', border: OutlineInputBorder()),
                onChanged: (v) => s.update((x) => x.sosPhone = v),
              ),

              // --- Аллергендер ---
              _title(L.t('allergens')),
              TextField(
                controller: _allergens,
                decoration: InputDecoration(hintText: L.t('allergensHint'), border: const OutlineInputBorder()),
                onChanged: (v) => s.update((x) => x.allergens = v),
              ),

              // --- Сервер ---
              _title(L.t('server')),
              TextField(
                controller: _server,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(hintText: 'http://192.168.1.10:8000', border: OutlineInputBorder()),
                onChanged: (v) => s.update((x) => x.serverUrl = v.trim()),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: _checking
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.wifi_find),
                label: Text(_checkMsg ?? L.t('check'), style: const TextStyle(fontSize: 16)),
                onPressed: _checking ? null : _check,
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
                onPressed: () => Navigator.pop(context),
                child: Text(L.t('save'), style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
