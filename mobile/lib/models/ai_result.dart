class AiResult {
  final bool success;
  final String mode;
  final String result;
  final String? warning;
  // --- жаңа өрістер ---
  final int? confidence; // 0-100
  final bool? found; // затты табу режимі
  final String? direction; // left | center | right
  final bool? expired; // өнімнің мерзімі өтті ме
  final List<String> allergens;
  final String? audioBase64; // серверден дайын дауыс (MP3)

  const AiResult({
    required this.success,
    required this.mode,
    required this.result,
    this.warning,
    this.confidence,
    this.found,
    this.direction,
    this.expired,
    this.allergens = const [],
    this.audioBase64,
  });

  bool get hasWarning => warning != null && warning!.isNotEmpty;

  factory AiResult.fromJson(Map<String, dynamic> json) {
    return AiResult(
      success: json['success'] == true,
      mode: json['mode']?.toString() ?? '',
      result: json['result']?.toString() ?? 'Нәтиже алынбады.',
      warning: json['warning']?.toString(),
      confidence: json['confidence'] is num ? (json['confidence'] as num).toInt() : null,
      found: json['found'] is bool ? json['found'] as bool : null,
      direction: json['direction']?.toString(),
      expired: json['expired'] is bool ? json['expired'] as bool : null,
      allergens: (json['allergens'] is List)
          ? (json['allergens'] as List).map((e) => e.toString()).toList()
          : const [],
      audioBase64: json['audio_base64']?.toString(),
    );
  }
}
