import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import '../models/ai_result.dart';
import 'settings_service.dart';

/// Дауыстап оқу.
/// 1) Сервер дайын табиғи дауыс (MP3) жіберсе — бірден соны ойнатамыз (қазақша дұрыс айтылады).
/// 2) Болмаса — телефонның өз дауысы (flutter_tts). Телефонда қазақ дауысы жоқ болса, орыс дауысы оқиды.
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  static const _locales = {'kk': 'kk-KZ', 'ru': 'ru-RU', 'en': 'en-US'};
  static final Map<String, bool> _available = {};
  int _n = 0;

  Future<void> speak(String text, {String? language}) async {
    final lang = language ?? AppSettings.instance.language;
    await stop();
    var locale = _locales[lang] ?? 'kk-KZ';
    if (!_available.containsKey(locale)) {
      try {
        _available[locale] = (await _tts.isLanguageAvailable(locale)) == true;
      } catch (_) {
        _available[locale] = false;
      }
    }
    if (_available[locale] == false && lang == 'kk') locale = 'ru-RU';
    await _tts.setLanguage(locale);
    // flutter_tts: 0.5 — қалыпты жылдамдық
    await _tts.setSpeechRate((0.5 * AppSettings.instance.speechSpeed).clamp(0.2, 0.9).toDouble());
    await _tts.speak(text);
  }

  /// Серверден келген MP3-ті ойнату (base64)
  Future<bool> playBase64(String? b64) async {
    if (b64 == null || b64.isEmpty) return false;
    try {
      await stop();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/voice_${_n++ % 4}.mp3');
      await file.writeAsBytes(base64Decode(b64), flush: true);
      await _player.play(DeviceFileSource(file.path));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Нәтижені бірден айту: алдымен табиғи AI дауысы, болмаса телефон дауысы
  Future<void> speakResult(AiResult r) async {
    if (AppSettings.instance.aiVoice && await playBase64(r.audioBase64)) return;
    final text = r.hasWarning && r.success ? '${r.warning}. ${r.result}' : r.result;
    await speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _tts.stop();
    _player.dispose();
  }
}
