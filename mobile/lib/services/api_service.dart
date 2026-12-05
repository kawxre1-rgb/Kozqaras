import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/ai_result.dart';
import 'settings_service.dart';

class ApiService {
  String get _base => AppSettings.instance.serverUrl.replaceAll(RegExp(r'/+$'), '');

  /// Ортақ өрістер: тіл, дауыс жылдамдығы, серверден дайын аудио керек пе
  Map<String, String> _common() {
    final s = AppSettings.instance;
    return {
      'language': s.language,
      'speed': s.speechSpeed.toStringAsFixed(2),
      'speak': s.aiVoice ? 'true' : 'false',
    };
  }

  Future<AiResult> sendImage({
    required File image,
    required String endpoint,
    Map<String, String> fields = const {},
  }) async {
    final uri = Uri.parse('$_base/api/$endpoint');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(await http.MultipartFile.fromPath('image', image.path));
    request.fields.addAll(_common());
    request.fields.addAll(fields);

    final streamed = await request.send().timeout(const Duration(seconds: 90));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 400) {
      throw Exception(decoded['detail'] ?? 'Сервер қатесі: ${response.statusCode}');
    }
    return AiResult.fromJson(decoded as Map<String, dynamic>);
  }

  /// Режим бойынша суретті жіберу (барлық режимдер үшін бір функция)
  Future<AiResult> analyze(File image, String modeKey, String endpoint,
      {String target = '', bool live = false}) {
    final s = AppSettings.instance;
    final fields = <String, String>{'live': live ? 'true' : 'false'};
    if (modeKey == 'find_object') fields['target'] = target;
    if (modeKey == 'translate') fields['target_language'] = s.language;
    if (modeKey == 'product' || modeKey == 'read_text') fields['allergens'] = s.allergens;
    return sendImage(image: image, endpoint: endpoint, fields: fields);
  }

  /// Суретке сұрақ: «Бағасы қанша?»
  Future<AiResult> ask(File image, String question) =>
      sendImage(image: image, endpoint: 'ask', fields: {'question': question});

  /// Дауыстық команда: аудио → {action, mode, target, question, language, heard}
  Future<Map<String, dynamic>> voiceCommand(File audio, {bool hasPhoto = false}) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_base/api/voice-command'));
    request.files.add(await http.MultipartFile.fromPath('audio', audio.path));
    request.fields['has_photo'] = hasPhoto ? 'true' : 'false';
    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// Кез келген мәтінді табиғи дауысқа айналдыру → MP3 (base64) немесе null
  Future<String?> tts(String text) async {
    final s = AppSettings.instance;
    try {
      final r = await http.post(Uri.parse('$_base/api/tts'), body: {
        'text': text,
        'language': s.language,
        'speed': s.speechSpeed.toStringAsFixed(2),
      }).timeout(const Duration(seconds: 20));
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      return j['audio_base64'] as String?;
    } catch (_) {
      return null;
    }
  }
}
