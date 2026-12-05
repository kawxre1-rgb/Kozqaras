import 'package:flutter/material.dart';
import 'services/settings_service.dart';

/// Интерфейс мәтіндері: қазақша, орысша, ағылшынша.
/// Қолданылуы: L.t('shoot')
class L {
  static String get lang => AppSettings.instance.language;

  static String t(String key) => _s[lang]?[key] ?? _s['kk']![key] ?? key;

  static const Map<String, Map<String, String>> _s = {
    'kk': {
      'heroTitle': 'Әлемді түсінуге\nақылды көмекші',
      'heroSub': 'Камераны бағыттаңыз — қосымша бірден дауыстап айтады.',
      'whatToDo': 'Не істегіңіз келеді?',
      'camera': 'Камерамен түсіру',
      'gallery': 'Галереядан таңдау',
      'processing': 'Сурет өңделіп жатыр...',
      'disclaimer': 'Ескерту: AI қателесуі мүмкін. Жолдан өту немесе дәрі қабылдау туралы шешімді тек қосымшаға сүйеніп қабылдамаңыз.',
      'about': 'Көру қабілеті төмен адамдарға күнделікті ақпаратты түсінуге көмектесетін MVP.',
      'info': 'Ақпарат',
      'm_read_text': 'Мәтінді оқу', 'm_describe_scene': 'Айналаны сипаттау', 'm_walk': 'Жолда',
      'm_find_object': 'Затты табу', 'm_bus': 'Автобус', 'm_product': 'Өнім көмекшісі', 'm_translate': 'Аудару',
      'd_read_text': 'Жазуды дауыстап оқиды', 'd_describe_scene': 'Алдыңызда не бар', 'd_walk': 'Кедергілер туралы ескертеді',
      'd_find_object': 'Затты іздеп, бағытын айтады', 'd_bus': 'Маршрут нөмірі мен бағыты', 'd_product': 'Бағасы, мерзімі, құрамы',
      'd_translate': 'Мәтінді таңдалған тілге аударады',
      'whatFind': 'Қандай затты іздейміз?', 'findHint': 'Мысалы: кілт', 'cancel': 'Болдырмау', 'search': 'Іздеу',
      'result': 'Нәтиже', 'speak': 'Дауыстап оқу', 'home': 'Басты бетке оралу', 'warning': 'Ескерту',
      'shoot': 'Түсіру', 'busy': 'Қарап жатырмын…', 'live': 'Үздіксіз', 'stopLive': 'Тоқтату', 'repeat': 'Қайта тыңдау',
      'holdToTalk': 'Басып тұрып сөйлеңіз', 'listening': 'Тыңдап тұрмын… жіберу үшін жіберіңіз',
      'cmdHelp': 'Мысалы: «өнім», «кілтімді тап», «бағасы қанша?», «қайтала», «SOS», «қарпін үлкейт»',
      'notUnderstood': 'Түсінбедім, қайталаңызшы.', 'micDenied': 'Микрофонға рұқсат берілмеді.',
      'doubleTap': 'Камераны екі рет түртсеңіз — сурет түседі', 'confidence': 'Сенімділік',
      'check': 'Байланысты тексеру', 'connOk': 'Байланыс бар ✅', 'connFail': 'Байланыс жоқ ❌', 'serverSays': 'Сервер қатесі', 'cameraError': 'Камера ашылмады. Рұқсатты тексеріңіз.', 'serverError': 'Серверге қосылу мүмкін болмады. Компьютер мен телефон бір Wi-Fi желісінде ме? Сервер мекенжайын баптаулардан тексеріңіз.',
      'pointCamera': 'Камераны бағыттап, «Түсіру» батырмасын басыңыз.',
      'left': 'Сол жақта', 'right': 'Оң жақта', 'center': 'Дәл алдыңызда',
      'sos': 'SOS', 'sosTitle': 'Көмек шақыру', 'sosSms': 'SMS жіберу', 'sosWa': 'WhatsApp', 'sosCall': 'Қоңырау шалу',
      'sosLocating': 'Орныңызды анықтап жатырмын…', 'sosNoLoc': 'Орынды анықтау мүмкін болмады, хабарлама картасыз жіберіледі.',
      'sosNoPhone': 'Алдымен баптауларда туысқанның нөмірін жазыңыз.', 'sosHelp': 'Маған көмек керек!', 'sosHere': 'Мен осы жердемін:', 'sosSaw': 'Соңғы көргенім:',
      'settings': 'Баптаулар', 'language': 'Тіл', 'textSize': 'Қаріп өлшемі', 'font': 'Шрифт', 'fontSystem': 'Жүйелік',
      'contrast': 'Жоғары контраст (қара-сары)', 'speechSpeed': 'Сөйлеу жылдамдығы', 'aiVoice': 'Табиғи AI дауысы (қазақша)',
      'aiVoiceSub': 'Өшірулі болса, телефонның өз дауысы оқиды', 'sosPhone': 'SOS нөмірі (туысқан)', 'allergens': 'Аллергия / тыйым салынған өнімдер',
      'allergensHint': 'жаңғақ, сүт, қант', 'server': 'Сервер мекенжайы', 'preview': 'Мысал мәтін: Сүт, 1 литр, 649 теңге.',
      'save': 'Сақтау', 'mode': 'Режим', 'askPhoto': 'Сұрақ қою', 'askHint': 'Мысалы: бағасы қанша?',
      'voiceHome': 'Дауыспен басқару',
    },
    'ru': {
      'heroTitle': 'Умный помощник,\nчтобы понимать мир',
      'heroSub': 'Наведите камеру — приложение сразу скажет вслух.',
      'whatToDo': 'Что вы хотите сделать?',
      'camera': 'Снять камерой', 'gallery': 'Выбрать из галереи', 'processing': 'Обрабатываю снимок...',
      'disclaimer': 'Внимание: ИИ может ошибаться. Не принимайте решения о переходе дороги или приёме лекарств, опираясь только на приложение.',
      'about': 'MVP, который помогает людям с нарушением зрения понимать повседневную информацию.',
      'info': 'Информация',
      'm_read_text': 'Читать текст', 'm_describe_scene': 'Описать вокруг', 'm_walk': 'В пути',
      'm_find_object': 'Найти предмет', 'm_bus': 'Автобус', 'm_product': 'Помощник по товарам', 'm_translate': 'Перевести',
      'd_read_text': 'Читает надписи вслух', 'd_describe_scene': 'Что перед вами', 'd_walk': 'Предупреждает о препятствиях',
      'd_find_object': 'Ищет предмет и говорит направление', 'd_bus': 'Номер и направление маршрута', 'd_product': 'Цена, срок годности, состав',
      'd_translate': 'Переводит текст на выбранный язык',
      'whatFind': 'Что ищем?', 'findHint': 'Например: ключи', 'cancel': 'Отмена', 'search': 'Искать',
      'result': 'Результат', 'speak': 'Прочитать вслух', 'home': 'На главную', 'warning': 'Внимание',
      'shoot': 'Снять', 'busy': 'Смотрю…', 'live': 'Непрерывно', 'stopLive': 'Стоп', 'repeat': 'Повторить',
      'holdToTalk': 'Удерживайте и говорите', 'listening': 'Слушаю… отпустите, чтобы отправить',
      'cmdHelp': 'Например: «товар», «найди ключи», «сколько стоит?», «повтори», «SOS», «крупнее шрифт»',
      'notUnderstood': 'Не понял, повторите, пожалуйста.', 'micDenied': 'Нет доступа к микрофону.',
      'doubleTap': 'Дважды коснитесь камеры — будет снимок', 'confidence': 'Уверенность',
      'check': 'Проверить связь', 'connOk': 'Связь есть ✅', 'connFail': 'Нет связи ❌', 'serverSays': 'Ошибка сервера', 'cameraError': 'Камера не открылась. Проверьте разрешение.', 'serverError': 'Не удалось подключиться к серверу. Телефон и компьютер в одной Wi-Fi сети? Проверьте адрес сервера в настройках.',
      'pointCamera': 'Наведите камеру и нажмите «Снять».',
      'left': 'Слева', 'right': 'Справа', 'center': 'Прямо перед вами',
      'sos': 'SOS', 'sosTitle': 'Вызвать помощь', 'sosSms': 'Отправить SMS', 'sosWa': 'WhatsApp', 'sosCall': 'Позвонить',
      'sosLocating': 'Определяю местоположение…', 'sosNoLoc': 'Не удалось определить место, сообщение уйдёт без карты.',
      'sosNoPhone': 'Сначала укажите номер родственника в настройках.', 'sosHelp': 'Мне нужна помощь!', 'sosHere': 'Я здесь:', 'sosSaw': 'Последнее, что я видел:',
      'settings': 'Настройки', 'language': 'Язык', 'textSize': 'Размер шрифта', 'font': 'Шрифт', 'fontSystem': 'Системный',
      'contrast': 'Высокий контраст (чёрно-жёлтый)', 'speechSpeed': 'Скорость речи', 'aiVoice': 'Естественный AI-голос',
      'aiVoiceSub': 'Если выключено — читает голос телефона', 'sosPhone': 'SOS-номер (родственник)', 'allergens': 'Аллергии / запрещённые продукты',
      'allergensHint': 'орехи, молоко, сахар', 'server': 'Адрес сервера', 'preview': 'Пример текста: Молоко, 1 литр, 649 тенге.',
      'save': 'Сохранить', 'mode': 'Режим', 'askPhoto': 'Задать вопрос', 'askHint': 'Например: сколько стоит?',
      'voiceHome': 'Голосовое управление',
    },
    'en': {
      'heroTitle': 'A smart helper\nto understand the world',
      'heroSub': 'Point the camera — the app speaks right away.',
      'whatToDo': 'What would you like to do?',
      'camera': 'Use the camera', 'gallery': 'Choose from gallery', 'processing': 'Processing the photo...',
      'disclaimer': 'Note: AI can make mistakes. Do not rely on the app alone for crossing roads or taking medicine.',
      'about': 'An MVP that helps people with low vision understand everyday information.',
      'info': 'About',
      'm_read_text': 'Read text', 'm_describe_scene': 'Describe scene', 'm_walk': 'Walking',
      'm_find_object': 'Find object', 'm_bus': 'Bus', 'm_product': 'Product assistant', 'm_translate': 'Translate',
      'd_read_text': 'Reads text aloud', 'd_describe_scene': 'What is in front of you', 'd_walk': 'Warns about obstacles',
      'd_find_object': 'Finds it and tells the direction', 'd_bus': 'Route number and direction', 'd_product': 'Price, expiry, ingredients',
      'd_translate': 'Translates text into your language',
      'whatFind': 'What are we looking for?', 'findHint': 'e.g. keys', 'cancel': 'Cancel', 'search': 'Search',
      'result': 'Result', 'speak': 'Read aloud', 'home': 'Back to home', 'warning': 'Warning',
      'shoot': 'Take photo', 'busy': 'Looking…', 'live': 'Live', 'stopLive': 'Stop', 'repeat': 'Repeat',
      'holdToTalk': 'Hold and speak', 'listening': 'Listening… release to send',
      'cmdHelp': 'E.g. "product", "find my keys", "how much is it?", "repeat", "SOS", "bigger text"',
      'notUnderstood': 'Sorry, I did not get that.', 'micDenied': 'Microphone access denied.',
      'doubleTap': 'Double-tap the camera to take a photo', 'confidence': 'Confidence',
      'check': 'Test connection', 'connOk': 'Connected ✅', 'connFail': 'No connection ❌', 'serverSays': 'Server error', 'cameraError': 'Camera did not open. Check the permission.', 'serverError': 'Could not reach the server. Are the phone and computer on the same Wi-Fi? Check the server address in settings.',
      'pointCamera': 'Point the camera and press "Take photo".',
      'left': 'On the left', 'right': 'On the right', 'center': 'Right in front of you',
      'sos': 'SOS', 'sosTitle': 'Call for help', 'sosSms': 'Send SMS', 'sosWa': 'WhatsApp', 'sosCall': 'Call',
      'sosLocating': 'Getting your location…', 'sosNoLoc': 'Could not get location; the message will go without a map.',
      'sosNoPhone': 'First add a relative\'s number in settings.', 'sosHelp': 'I need help!', 'sosHere': 'I am here:', 'sosSaw': 'What I last saw:',
      'settings': 'Settings', 'language': 'Language', 'textSize': 'Text size', 'font': 'Font', 'fontSystem': 'System',
      'contrast': 'High contrast (black & yellow)', 'speechSpeed': 'Speech speed', 'aiVoice': 'Natural AI voice',
      'aiVoiceSub': 'When off, the phone\'s own voice reads', 'sosPhone': 'SOS number (relative)', 'allergens': 'Allergies / foods to avoid',
      'allergensHint': 'nuts, milk, sugar', 'server': 'Server address', 'preview': 'Sample text: Milk, 1 litre, 649 tenge.',
      'save': 'Save', 'mode': 'Mode', 'askPhoto': 'Ask', 'askHint': 'e.g. how much is it?',
      'voiceHome': 'Voice control',
    },
  };
}

/// Режимдер: кілт → API эндпоинт, белгіше
class AppMode {
  final String key;
  final String endpoint;
  final IconData icon;
  final bool live; // үздіксіз режимге жарайды ма
  const AppMode(this.key, this.endpoint, this.icon, {this.live = false});

  String get title => L.t('m_$key');
  String get subtitle => L.t('d_$key');

  static const List<AppMode> all = [
    AppMode('read_text', 'read-text', Icons.document_scanner_outlined),
    AppMode('describe_scene', 'describe-scene', Icons.photo_camera_back_outlined, live: true),
    AppMode('walk', 'walk', Icons.directions_walk, live: true),
    AppMode('find_object', 'find-object', Icons.search, live: true),
    AppMode('bus', 'bus', Icons.directions_bus_outlined),
    AppMode('product', 'product', Icons.shopping_basket_outlined),
    AppMode('translate', 'translate', Icons.translate),
  ];

  static AppMode byKey(String key) => all.firstWhere((m) => m.key == key, orElse: () => all.first);
}
