// Режимдер (сервердің эндпоинттерімен бірдей) және 3 тілдегі интерфейс мәтіндері
export const MODES = [
  { key: 'read_text', endpoint: 'read-text', icon: '📖' },
  { key: 'describe_scene', endpoint: 'describe-scene', icon: '👁', live: true },
  { key: 'walk', endpoint: 'walk', icon: '🚶', live: true },
  { key: 'find_object', endpoint: 'find-object', icon: '🔍', live: true },
  { key: 'bus', endpoint: 'bus', icon: '🚌' },
  { key: 'product', endpoint: 'product', icon: '🛒' },
  { key: 'translate', endpoint: 'translate', icon: '🔤' },
];
export const modeByKey = k => MODES.find(m => m.key === k) || MODES[0];

export const FONTS = [
  { key: 'system', regular: undefined, bold: undefined },
  { key: 'Noto Sans', regular: 'NotoSans_400Regular', bold: 'NotoSans_700Bold' },
  { key: 'PT Sans', regular: 'PTSans_400Regular', bold: 'PTSans_700Bold' },
  { key: 'Noto Serif', regular: 'NotoSerif_400Regular', bold: 'NotoSerif_700Bold' },
];

export const T = {
  kk: {
    tag: 'Камераны бағыттаңыз — бірден айтып беремін',
    m: { read_text: 'Мәтінді оқу', describe_scene: 'Айналаны сипаттау', walk: 'Жолда', find_object: 'Затты табу', bus: 'Автобус', product: 'Өнім көмекшісі', translate: 'Аудару' },
    shoot: 'Түсіру', busy: 'Қарап жатырмын…', live: 'Үздіксіз', liveOn: 'Тоқтату', again: 'Қайта тыңдау', set: 'Баптаулар',
    start: 'Режимді таңдап, «Түсіру» батырмасын басыңыз немесе камераны екі рет түртіңіз.',
    tq: 'Нені іздейміз?', tqp: 'мысалы: кілт, телефон', aq: 'Осы сурет туралы сұрақ', send: 'Сұрау',
    chips: ['Бағасы қанша?', 'Түсі қандай?', 'Тағы не жазылған?', 'Қалай пайдаланамын?'],
    conf: 'Сенімділік', hist: 'Соңғы нәтижелер', noTarget: 'Алдымен не іздейтініңізді жазыңыз.',
    perm: 'Қосымша жұмыс істеуі үшін камераға рұқсат керек.', permBtn: 'Рұқсат беру',
    errNet: 'Серверге қосылу мүмкін болмады. Компьютер мен телефон бір Wi-Fi желісінде ме? Баптаулардағы сервер мекенжайын тексеріңіз.',
    errServer: 'Сервер қате қайтарды.', noServer: 'Баптауларда сервер мекенжайын жазыңыз.',
    hold: 'Басып тұрып сөйлеңіз', listening: 'Тыңдап тұрмын… жіберу үшін жіберіңіз', notUnderstood: 'Түсінбедім, қайталаңызшы.',
    micPerm: 'Дауыспен басқару үшін микрофонға рұқсат керек.', dbl: 'Камераны екі рет түртсеңіз — сурет түседі',
    cmdHelp: 'Мысалы: «өнім», «кілтімді тап», «бағасы қанша?», «қайтала», «SOS», «қарпін үлкейт»',
    sosT: 'Көмек шақыру', sms: '💬 SMS жіберу', wa: '🟢 WhatsApp', callB: '📞 Қоңырау шалу', cancel: 'Болдырмау',
    sosPrep: 'Орныңызды анықтап жатырмын…', sosNoLoc: 'Орынды анықтау мүмкін болмады, хабарлама картасыз жіберіледі.', noContact: 'Алдымен баптауларда туысқанның нөмірін жазыңыз.',
    lang: 'Тіл', server: 'Сервер мекенжайы', check: 'Тексеру', ok: 'Байланыс бар ✅', bad: 'Байланыс жоқ ❌',
    size: 'Қаріп өлшемі', font: 'Шрифт', fontSystem: 'Жүйелік', contrast: 'Жоғары контраст (қара-сары)', on: 'Қосулы', off: 'Өшірулі',
    rate: 'Сөйлеу жылдамдығы', voice: 'Дауыс', voiceAI: 'Табиғи AI дауысы', voicePhone: 'Телефон дауысы',
    voiceNote: 'AI дауысы қазақшаны дұрыс айтады (серверден). Телефон дауысында қазақша болмауы мүмкін.',
    contact: 'SOS нөмірі (туысқан)', algL: 'Аллергия / тыйым салынған өнімдер', algP: 'жаңғақ, сүт, қант', close: 'Жабу',
    preview: 'Мысал: Сүт, 1 литр, 649 теңге.',
  },
  ru: {
    tag: 'Наведите камеру — сразу скажу вслух',
    m: { read_text: 'Читать текст', describe_scene: 'Описать вокруг', walk: 'В пути', find_object: 'Найти предмет', bus: 'Автобус', product: 'Помощник по товарам', translate: 'Перевести' },
    shoot: 'Снять', busy: 'Смотрю…', live: 'Непрерывно', liveOn: 'Стоп', again: 'Повторить', set: 'Настройки',
    start: 'Выберите режим и нажмите «Снять» или дважды коснитесь камеры.',
    tq: 'Что ищем?', tqp: 'например: ключи, телефон', aq: 'Вопрос об этом снимке', send: 'Спросить',
    chips: ['Сколько стоит?', 'Какого цвета?', 'Что ещё написано?', 'Как пользоваться?'],
    conf: 'Уверенность', hist: 'Последние результаты', noTarget: 'Сначала напишите, что искать.',
    perm: 'Приложению нужен доступ к камере.', permBtn: 'Разрешить',
    errNet: 'Не удалось подключиться к серверу. Телефон и компьютер в одной Wi-Fi сети? Проверьте адрес сервера в настройках.',
    errServer: 'Сервер вернул ошибку.', noServer: 'Укажите адрес сервера в настройках.',
    hold: 'Удерживайте и говорите', listening: 'Слушаю… отпустите, чтобы отправить', notUnderstood: 'Не понял, повторите, пожалуйста.',
    micPerm: 'Для голосового управления нужен доступ к микрофону.', dbl: 'Дважды коснитесь камеры — будет снимок',
    cmdHelp: 'Например: «товар», «найди ключи», «сколько стоит?», «повтори», «SOS», «крупнее шрифт»',
    sosT: 'Вызвать помощь', sms: '💬 Отправить SMS', wa: '🟢 WhatsApp', callB: '📞 Позвонить', cancel: 'Отмена',
    sosPrep: 'Определяю местоположение…', sosNoLoc: 'Не удалось определить место, сообщение уйдёт без карты.', noContact: 'Сначала укажите номер родственника в настройках.',
    lang: 'Язык', server: 'Адрес сервера', check: 'Проверить', ok: 'Связь есть ✅', bad: 'Нет связи ❌',
    size: 'Размер шрифта', font: 'Шрифт', fontSystem: 'Системный', contrast: 'Высокий контраст (чёрно-жёлтый)', on: 'Вкл', off: 'Выкл',
    rate: 'Скорость речи', voice: 'Голос', voiceAI: 'Естественный AI-голос', voicePhone: 'Голос телефона',
    voiceNote: 'AI-голос приходит с сервера и звучит естественно.',
    contact: 'SOS-номер (родственник)', algL: 'Аллергии / запрещённые продукты', algP: 'орехи, молоко, сахар', close: 'Закрыть',
    preview: 'Пример: Молоко, 1 литр, 649 тенге.',
  },
  en: {
    tag: 'Point the camera — I will tell you right away',
    m: { read_text: 'Read text', describe_scene: 'Describe scene', walk: 'Walking', find_object: 'Find object', bus: 'Bus', product: 'Product assistant', translate: 'Translate' },
    shoot: 'Take photo', busy: 'Looking…', live: 'Live', liveOn: 'Stop', again: 'Repeat', set: 'Settings',
    start: 'Choose a mode and press "Take photo" or double-tap the camera.',
    tq: 'What are we looking for?', tqp: 'e.g. keys, phone', aq: 'Ask about this photo', send: 'Ask',
    chips: ['How much is it?', 'What colour?', 'What else is written?', 'How do I use it?'],
    conf: 'Confidence', hist: 'Recent results', noTarget: 'First type what to look for.',
    perm: 'The app needs camera access.', permBtn: 'Allow',
    errNet: 'Could not reach the server. Are the phone and computer on the same Wi-Fi? Check the server address in settings.',
    errServer: 'The server returned an error.', noServer: 'Set the server address in settings.',
    hold: 'Hold and speak', listening: 'Listening… release to send', notUnderstood: 'Sorry, I did not get that.',
    micPerm: 'Voice control needs microphone access.', dbl: 'Double-tap the camera to take a photo',
    cmdHelp: 'E.g. "product", "find my keys", "how much is it?", "repeat", "SOS", "bigger text"',
    sosT: 'Call for help', sms: '💬 Send SMS', wa: '🟢 WhatsApp', callB: '📞 Call', cancel: 'Cancel',
    sosPrep: 'Getting your location…', sosNoLoc: 'Could not get location; the message will go without a map.', noContact: "First add a relative's number in settings.",
    lang: 'Language', server: 'Server address', check: 'Check', ok: 'Connected ✅', bad: 'No connection ❌',
    size: 'Text size', font: 'Font', fontSystem: 'System', contrast: 'High contrast (black & yellow)', on: 'On', off: 'Off',
    rate: 'Speech speed', voice: 'Voice', voiceAI: 'Natural AI voice', voicePhone: 'Phone voice',
    voiceNote: 'The AI voice comes from the server and sounds natural.',
    contact: "SOS number (relative)", algL: 'Allergies / foods to avoid', algP: 'nuts, milk, sugar', close: 'Close',
    preview: 'Sample: Milk, 1 litre, 649 tenge.',
  },
};

// Екі тема: SeeForMe көк (қалыпты) және қара-сары жоғары контраст
export const THEMES = {
  normal: { bg: '#FAFCFF', card: '#F0F5FF', ink: '#0E1B2E', sub: '#53647A', accent: '#1558B0', onAccent: '#FFFFFF', head: '#1558B0', onHead: '#FFFFFF', line: '#1558B0', input: '#FFFFFF', bar: '#DCE6F5' },
  contrast: { bg: '#0B0B0B', card: '#181818', ink: '#FFFFFF', sub: '#CCCCCC', accent: '#FFD400', onAccent: '#0B0B0B', head: '#FFD400', onHead: '#0B0B0B', line: '#FFD400', input: '#181818', bar: '#333333' },
};
export const RED = '#E5243B';
export const GREEN = '#2E9E5B';
