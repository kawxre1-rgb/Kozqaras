import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../config.dart';
import '../l10n.dart';
import '../models/ai_result.dart';
import '../services/api_service.dart';
import '../services/command_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import '../widgets/sos_sheet.dart';
import 'settings_screen.dart';

const _yellow = Color(0xFFFFD400);
const _red = Color(0xFFE5243B);
const _green = Color(0xFF3DDC84);

/// Тірі камера экраны: камераны бағыттайсыз → «Түсіру» (немесе экранды екі рет түрту)
/// → AI талдайды → нәтиже бірден дауыстап айтылады.
class CameraScreen extends StatefulWidget {
  final String initialMode;
  const CameraScreen({super.key, this.initialMode = 'describe_scene'});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  final _api = ApiService();
  final _voice = VoiceService();
  final _sound = SoundService();
  final _cmd = CommandService();

  CameraController? _cam;
  bool _camFailed = false;
  late AppMode _mode = AppMode.byKey(widget.initialMode);
  String _target = '';
  bool _busy = false;
  bool _live = false;
  bool _rec = false;
  bool _holding = false;
  AiResult? _result;
  File? _lastPhoto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _voice.speak('${_mode.title}. ${L.t('pointCamera')}'));
  }

  Future<void> _initCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw Exception('no camera');
      final back = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cams.first);
      final c = CameraController(back, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      try {
        await c.setFlashMode(FlashMode.off);
      } catch (_) {}
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _cam = c;
        _camFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _camFailed = true);
    }
  }

  // Қосымша фонға кеткенде камераны босатып, қайта оралғанда қосамыз
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final c = _cam;
      if (c != null) {
        setState(() {
          _cam = null;
          _live = false;
        });
        c.dispose();
      }
    } else if (state == AppLifecycleState.resumed && _cam == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live = false;
    _cam?.dispose();
    _voice.dispose();
    _sound.dispose();
    _cmd.dispose();
    super.dispose();
  }

  // ---------------- Түсіру және талдау ----------------

  Future<void> _capture({bool live = false}) async {
    final c = _cam;
    if (_busy || _rec || c == null || !c.value.isInitialized || c.value.isTakingPicture) return;
    if (_mode.key == 'find_object' && _target.trim().isEmpty) {
      if (live) return;
      final t = await _askText(L.t('whatFind'), L.t('findHint'));
      if (t == null || t.trim().isEmpty) return;
      setState(() => _target = t.trim());
    }
    if (!live) {
      HapticFeedback.mediumImpact();
      unawaited(_sound.play('shot'));
      await _voice.stop();
    }
    setState(() => _busy = true);
    try {
      final pic = await c.takePicture();
      await _analyzeFile(File(pic.path), live: live);
    } catch (e) {
      _onError(e);
    }
  }

  Future<void> _analyzeFile(File file, {bool live = false}) async {
    if (!_busy) setState(() => _busy = true);
    _lastPhoto = file;
    try {
      final r = await _api.analyze(file, _mode.key, _mode.endpoint, target: _target, live: live);
      if (!mounted) return;
      setState(() => _busy = false);
      await _show(r);
    } catch (e) {
      _onError(e);
    }
  }

  void _onError([Object? e]) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _live = false;
    });
    // Сервер жауап берсе — нақты себебін көрсетеміз, әйтпесе байланыс қатесі
    final msg = e is ServerException ? '${L.t('serverSays')}: ${e.message}' : L.t('serverError');
    _show(AiResult(success: false, mode: _mode.key, result: msg));
    _voice.speak(msg);
  }

  /// Нәтижені көрсету + діріл + дыбыс сигналы (радар) + бірден дауыстап айту
  Future<void> _show(AiResult r) async {
    setState(() => _result = r);
    if (!r.success || r.hasWarning) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    if (r.found != null) {
      await _sound.radar(r.found!, r.direction);
    } else {
      await _sound.play(r.success && !r.hasWarning ? 'ok' : 'warn');
    }
    if (!mounted) return;
    await _voice.speakResult(r);
  }

  Future<void> _askAboutPhoto(String question) async {
    final photo = _lastPhoto;
    if (photo == null) return _capture();
    await _voice.stop();
    setState(() => _busy = true);
    try {
      final r = await _api.ask(photo, question);
      if (!mounted) return;
      setState(() => _busy = false);
      await _show(r);
    } catch (e) {
      _onError(e);
    }
  }

  // ---------------- Үздіксіз режим ----------------

  Future<void> _toggleLive() async {
    if (_live) {
      setState(() => _live = false);
      await _voice.stop();
      return;
    }
    if (!_mode.live) return;
    setState(() => _live = true);
    while (_live && mounted) {
      await _capture(live: true);
      await Future.delayed(AppConfig.liveInterval);
    }
  }

  void _setMode(AppMode m, {bool speak = true}) {
    setState(() {
      _mode = m;
      if (!m.live) _live = false;
    });
    HapticFeedback.selectionClick();
    if (speak) _voice.speak(m.title);
  }

  Future<void> _pickGallery() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1800);
    if (x == null || !mounted) return;
    if (_mode.key == 'find_object' && _target.isEmpty) {
      final t = await _askText(L.t('whatFind'), L.t('findHint'));
      if (t == null || t.trim().isEmpty) return;
      setState(() => _target = t.trim());
    }
    await _analyzeFile(File(x.path));
  }

  // ---------------- Дауыспен басқару ----------------

  Future<void> _startRec() async {
    if (_rec || _busy) return;
    setState(() => _live = false);
    await _voice.stop();
    await _sound.play('rec');
    final ok = await _cmd.start();
    if (!ok) {
      _voice.speak(L.t('micDenied'));
      return;
    }
    if (!_holding) {
      // батырма жазу басталмай жатып жіберілді
      await _cmd.stop();
      return;
    }
    HapticFeedback.heavyImpact();
    if (mounted) setState(() => _rec = true);
  }

  Future<void> _stopRec() async {
    if (!_rec) return;
    setState(() {
      _rec = false;
      _busy = true;
    });
    try {
      final f = await _cmd.stop();
      if (f == null) return;
      final c = await _api.voiceCommand(f, hasPhoto: _lastPhoto != null);
      if (!mounted) return;
      setState(() => _busy = false);
      await _runCommand(c);
    } catch (e) {
      _voice.speak(e is ServerException ? '${L.t('serverSays')}: ${e.message}' : L.t('serverError'));
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Future<void> _runCommand(Map<String, dynamic> c) async {
    final action = c['action']?.toString() ?? 'none';
    final s = AppSettings.instance;
    if (action == 'mode' && c['mode'] is String) {
      _setMode(AppMode.byKey(c['mode'] as String), speak: false);
      final t = c['target'];
      if (t is String && t.isNotEmpty) setState(() => _target = t);
      await _sound.play('ok');
      _voice.speak(_mode.key == 'find_object' && _target.isNotEmpty ? '${_mode.title}: $_target' : _mode.title);
    } else if (action == 'shoot') {
      await _capture();
    } else if (action == 'ask' && c['question'] is String) {
      await _askAboutPhoto(c['question'] as String);
    } else if (action == 'repeat') {
      if (_result != null) await _voice.speakResult(_result!);
    } else if (action == 'stop') {
      setState(() => _live = false);
      await _voice.stop();
    } else if (action == 'live') {
      if (!_mode.live) _setMode(AppMode.byKey('walk'), speak: false);
      if (!_live) unawaited(_toggleLive());
    } else if (action == 'sos') {
      await _sos();
    } else if (action == 'settings') {
      await _openSettings();
    } else if (action == 'bigger_text') {
      await s.update((x) => x.textScale += 0.2);
      await _sound.play('ok');
    } else if (action == 'smaller_text') {
      await s.update((x) => x.textScale -= 0.2);
      await _sound.play('ok');
    } else if (action == 'language' && ['kk', 'ru', 'en'].contains(c['language'])) {
      await s.update((x) => x.language = c['language'] as String);
      _voice.speak(_mode.title);
    } else {
      await _sound.play('warn');
      _voice.speak(L.t('notUnderstood'));
    }
  }

  // ---------------- Көмекші терезелер ----------------

  Future<void> _sos() async {
    setState(() => _live = false);
    await _voice.stop();
    if (!mounted) return;
    await showSos(context, lastSeen: _result?.success == true ? _result!.result : null, voice: _voice);
  }

  Future<void> _openSettings() async {
    setState(() => _live = false);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (mounted) setState(() {});
  }

  Future<String?> _askText(String title, String hint) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(L.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(L.t('search'))),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  // ---------------- Интерфейс ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_mode.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Semantics(
              label: L.t('sosTitle'),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _red, foregroundColor: Colors.white),
                onPressed: _sos,
                child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              ),
            ),
          ),
          IconButton(tooltip: L.t('settings'), icon: const Icon(Icons.settings), onPressed: _openSettings),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 5, child: _cameraView()),
            _modeBar(),
            _controls(),
            Expanded(flex: 4, child: _resultPanel()),
          ],
        ),
      ),
    );
  }

  Widget _cameraView() {
    final c = _cam;
    final dir = _result?.direction;
    return GestureDetector(
      onDoubleTap: () => _capture(),
      child: Semantics(
        button: true,
        label: L.t('doubleTap'),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _yellow, width: 3),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (c != null && c.value.isInitialized)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: c.value.previewSize?.height ?? 300,
                    height: c.value.previewSize?.width ?? 400,
                    child: CameraPreview(c),
                  ),
                )
              else
                Center(
                  child: _camFailed
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(L.t('cameraError'), textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 18)),
                        )
                      : const CircularProgressIndicator(color: _yellow),
                ),
              if (_busy)
                Container(
                  color: Colors.black45,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(color: _yellow),
                      const SizedBox(height: 10),
                      Text(L.t('busy'), style: const TextStyle(color: _yellow, fontSize: 20, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
              if (_rec)
                Container(
                  color: const Color(0x99E5243B),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(20),
                  child: Text('🎙 ${L.t('listening')}', textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              if (_live)
                Positioned(
                  top: 12, left: 0, right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(99)),
                      child: const Text('● LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              // Радар көрсеткіші: зат қай жақта
              if (!_busy && !_rec && _result?.found == true)
                Align(
                  alignment: dir == 'left' ? Alignment.centerLeft : dir == 'right' ? Alignment.centerRight : Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Icon(
                      dir == 'left' ? Icons.arrow_back : dir == 'right' ? Icons.arrow_forward : Icons.gps_fixed,
                      size: 80, color: _yellow,
                      semanticLabel: L.t(dir ?? 'center'),
                    ),
                  ),
                ),
              if (!_busy && !_rec)
                Positioned(
                  bottom: 10, left: 0, right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)),
                      child: Text(L.t('doubleTap'), style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeBar() {
    final h = MediaQuery.textScalerOf(context).scale(15) + 42;
    return SizedBox(
      height: h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: AppMode.all
            .map((m) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(m.icon, size: 20, color: m.key == _mode.key ? Colors.black : _yellow),
                    label: Text(m.title),
                    labelStyle: TextStyle(
                      color: m.key == _mode.key ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: const Color(0xFF1E1E1E),
                    selectedColor: _yellow,
                    side: const BorderSide(color: _yellow),
                    selected: m.key == _mode.key,
                    onSelected: (_) => _setMode(m),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _yellow,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(0, 64),
                  ),
                  onPressed: _busy ? null : () => _capture(),
                  icon: const Icon(Icons.camera_alt, size: 28),
                  label: Text(_busy ? L.t('busy') : L.t('shoot'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ),
              if (_mode.live) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _live ? _red : Colors.transparent,
                      side: BorderSide(color: _live ? _red : _yellow, width: 2),
                      minimumSize: const Size(0, 64),
                    ),
                    onPressed: _toggleLive,
                    icon: Icon(_live ? Icons.stop : Icons.loop),
                    label: Text(_live ? L.t('stopLive') : L.t('live'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: L.t('gallery'),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: _yellow, width: 2),
                  minimumSize: const Size(64, 64),
                ),
                onPressed: _busy ? null : _pickGallery,
                icon: const Icon(Icons.photo_library),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Басып тұрып сөйлеу
          GestureDetector(
            onLongPressStart: (_) {
              _holding = true;
              _startRec();
            },
            onLongPressEnd: (_) {
              _holding = false;
              _stopRec();
            },
            onTap: () => _voice.speak('${L.t('holdToTalk')}. ${L.t('cmdHelp')}'),
            child: Semantics(
              button: true,
              label: L.t('holdToTalk'),
              hint: L.t('cmdHelp'),
              child: Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _rec ? _red : const Color(0xFF1E1E1E),
                  border: Border.all(color: _rec ? _red : _yellow, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.mic, color: Colors.white),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(_rec ? L.t('listening') : L.t('holdToTalk'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultPanel() {
    final r = _result;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF181818),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: r != null && r.hasWarning ? _red : Colors.transparent, width: 3),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (r != null && r.hasWarning)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(12)),
                child: Text('⚠️ ${r.warning}',
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
              ),
            Semantics(
              liveRegion: true,
              child: Text(
                r?.result ?? L.t('pointCamera'),
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
            if (r?.confidence != null) ...[
              const SizedBox(height: 10),
              Text('${L.t('confidence')}: ${r!.confidence}%', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: r.confidence! / 100,
                  minHeight: 10,
                  color: r.confidence! < 60 ? _red : _green,
                  backgroundColor: const Color(0xFF333333),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                      side: const BorderSide(color: _yellow, width: 2),
                    ),
                    onPressed: r == null ? null : () => _voice.speakResult(r),
                    icon: const Icon(Icons.volume_up),
                    label: Text(L.t('repeat')),
                  ),
                ),
                if (_lastPhoto != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 52),
                        side: const BorderSide(color: _yellow, width: 2),
                      ),
                      onPressed: _busy
                          ? null
                          : () async {
                              final q = await _askText(L.t('askPhoto'), L.t('askHint'));
                              if (q != null && q.trim().isNotEmpty) await _askAboutPhoto(q.trim());
                            },
                      icon: const Icon(Icons.help_outline),
                      label: Text(L.t('askPhoto')),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
