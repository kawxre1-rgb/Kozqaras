class AppConfig {
  // Android emulator: http://10.0.2.2:8000
  // iOS simulator: http://127.0.0.1:8000
  // Physical phone: use your computer's local network IP.
  // Шынайы телефон: компьютердің IP мекенжайы, мысалы 'http://192.168.1.10:8000'
  // (ipconfig командасымен табасыз, README қараңыз). Оны қосымшаның баптауларынан да өзгертуге болады.
  static const String apiBaseUrl = 'http://10.0.2.2:8000';

  // Үздіксіз режимде суреттер арасындағы үзіліс.
  // Gemini тегін лимиті минутына ~10 сұраныс — 6 секундтан аз қоймаңыз.
  static const Duration liveInterval = Duration(seconds: 6);
}
