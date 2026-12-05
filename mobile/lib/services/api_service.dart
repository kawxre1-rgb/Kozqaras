import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../models/ai_result.dart';
import 'settings_service.dart';

/// Сервер қатесі (мысалы, Gemini кілті жоқ) — хабарламасы пайдаланушыға көрсетіледі
class ServerException implements Exception {
  final String message;
  ServerException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  // Сервер жауап бермесе, 8 секундта қосылу тоқтатылады (бұрын шексіз күтетін)
  static final http.Client _client =
      IOClient(HttpClient()..connectionTimeout = const Duration(seconds: 8));

  /// Серверді тексеру: null — бәрі дұрыс, әйтпесе себебі
  Future<String?> health() async {
    try {
      final r = await _client.get(Uri.parse('$_base/api/health')).timeout(const Duration(seconds: 10));
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode != 200) return 'HTTP ${r.statusCode}';
      if (j['ai'] != true) return 'AI off: GEMINI_API_KEY (.env)';
      return null;
    } on TimeoutException {
      return 'timeout: $_base';
    } catch (e) {
      return '$e';
    }
  }

  Future<http.Response> _send(http.MultipartRequest request, Duration timeout) async {
    final streamed = await _client.send(request).timeout(timeout);
    return http.Response.fromStream(streamed).timeout(timeout);
  }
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

    final response = await _send(request, const Duration(seconds: 60));
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw ServerException('HTTP ${response.statusCode}');
    }
    if (response.statusCode >= 400) {
      throw ServerException('${decoded is Map ? (decoded['detail'] ?? '') : ''} (HTTP ${response.statusCode})');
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
    final response = await _send(request, const Duration(seconds: 45));
    if (response.statusCode >= 400) throw ServerException('HTTP ${response.statusCode}');
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// Кез келген мәтінді табиғи дауысқа айналдыру → MP3 (base64) немесе null
  Future<String?> tts(String text) async {
    final s = AppSettings.instance;
    try {
      final r = await _client.post(Uri.parse('$_base/api/tts'), body: {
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
