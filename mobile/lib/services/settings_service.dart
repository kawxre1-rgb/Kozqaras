import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

/// Қосымшаның баптаулары: тіл, қаріп өлшемі, шрифт, контраст, дауыс, SOS нөмірі.
/// Өзгерген сайын бүкіл қосымша қайта сызылады және телефонда сақталады.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  String language = 'kk'; // kk | ru | en
  double textScale = 1.0; // 0.9 … 2.0
  String fontFamily = 'system'; // system | Noto Sans | PT Sans | Noto Serif
  bool highContrast = false; // қара-сары жоғары контраст
  double speechSpeed = 1.0; // 0.7 … 1.6
  bool aiVoice = true; // серверден табиғи қазақша дауыс
  String sosPhone = '';
  String allergens = '';
  String serverUrl = AppConfig.apiBaseUrl;

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    language = p.getString('language') ?? language;
    textScale = p.getDouble('textScale') ?? textScale;
    fontFamily = p.getString('fontFamily') ?? fontFamily;
    highContrast = p.getBool('highContrast') ?? highContrast;
    speechSpeed = p.getDouble('speechSpeed') ?? speechSpeed;
    aiVoice = p.getBool('aiVoice') ?? aiVoice;
    sosPhone = p.getString('sosPhone') ?? sosPhone;
    allergens = p.getString('allergens') ?? allergens;
    serverUrl = p.getString('serverUrl') ?? serverUrl;
  }

  Future<void> update(void Function(AppSettings s) change) async {
    change(this);
    textScale = textScale.clamp(0.9, 2.0).toDouble();
    speechSpeed = speechSpeed.clamp(0.7, 1.6).toDouble();
    notifyListeners();
    final p = _prefs ?? await SharedPreferences.getInstance();
    await p.setString('language', language);
    await p.setDouble('textScale', textScale);
    await p.setString('fontFamily', fontFamily);
    await p.setBool('highContrast', highContrast);
    await p.setDouble('speechSpeed', speechSpeed);
    await p.setBool('aiVoice', aiVoice);
    await p.setString('sosPhone', sosPhone);
    await p.setString('allergens', allergens);
    await p.setString('serverUrl', serverUrl);
  }
}
