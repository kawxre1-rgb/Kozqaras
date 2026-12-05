import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

/// Дыбыс сигналдары және стерео радар.
/// Дыбыстар телефонның өзінде WAV ретінде жасалады — интернет керек емес.
/// Радар: зат сол жақта болса — сигнал сол құлақтан, оң жақта — оң құлақтан (құлаққаппен).
class SoundService {
  final AudioPlayer _player = AudioPlayer();
  final Map<String, String> _files = {};
  static const int _rate = 22050;

  // _Tone(жиілік, басталуы сек, ұзақтығы сек, pan -1..1, дыбыс қаттылығы)
  static final Map<String, List<_Tone>> _sounds = {
    'ok': [_Tone(660, 0, .15), _Tone(990, .13, .25)],
    'warn': [_Tone(330, 0, .2, vol: .6), _Tone(330, .28, .2, vol: .6), _Tone(330, .56, .2, vol: .6)],
    'shot': [_Tone(1300, 0, .06, vol: .4)],
    'rec': [_Tone(880, 0, .1, vol: .4)],
    'notfound': [_Tone(220, 0, .6, vol: .4)],
    'left': [for (var i = 0; i < 4; i++) _Tone(880, i * .3, .14, pan: -1)],
    'right': [for (var i = 0; i < 4; i++) _Tone(880, i * .3, .14, pan: 1)],
    'center': [for (var i = 0; i < 5; i++) _Tone(1040, i * .15, .1)],
  };

  static Uint8List _wav(List<_Tone> tones) {
    final total = tones.map((t) => t.start + t.dur).reduce(max) + 0.05;
    final n = (total * _rate).ceil();
    final l = Float64List(n), r = Float64List(n);
    for (final t in tones) {
      final s0 = (t.start * _rate).floor(), len = (t.dur * _rate).floor();
      final gl = t.vol * min(1.0, 1 - t.pan), gr = t.vol * min(1.0, 1 + t.pan);
      for (var i = 0; i < len && s0 + i < n; i++) {
        final env = min(1.0, i / (_rate * .01)) * min(1.0, (len - i) / (_rate * .03));
        final v = sin(2 * pi * t.freq * i / _rate) * env;
        l[s0 + i] += v * gl;
        r[s0 + i] += v * gr;
      }
    }
    final data = n * 4;
    final b = ByteData(44 + data);
    void w(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        b.setUint8(o + i, s.codeUnitAt(i));
      }
    }
    w(0, 'RIFF'); b.setUint32(4, 36 + data, Endian.little); w(8, 'WAVE'); w(12, 'fmt ');
    b.setUint32(16, 16, Endian.little); b.setUint16(20, 1, Endian.little); b.setUint16(22, 2, Endian.little);
    b.setUint32(24, _rate, Endian.little); b.setUint32(28, _rate * 4, Endian.little);
    b.setUint16(32, 4, Endian.little); b.setUint16(34, 16, Endian.little);
    w(36, 'data'); b.setUint32(40, data, Endian.little);
    for (var i = 0; i < n; i++) {
      b.setInt16(44 + i * 4, (l[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
      b.setInt16(46 + i * 4, (r[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
    }
    return b.buffer.asUint8List();
  }

  Future<String> _file(String kind) async {
    final cached = _files[kind];
    if (cached != null) return cached;
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/snd_$kind.wav');
    await f.writeAsBytes(_wav(_sounds[kind]!), flush: true);
    return _files[kind] = f.path;
  }

  /// Дыбысты ойнатып, біткенше күтеді (сосын сөйлеу басталады)
  Future<void> play(String kind) async {
    try {
      final tones = _sounds[kind]!;
      final ms = ((tones.map((t) => t.start + t.dur).reduce(max) + .05) * 1000).round();
      await _player.stop();
      await _player.play(DeviceFileSource(await _file(kind)));
      await Future.delayed(Duration(milliseconds: ms));
    } catch (_) {}
  }

  /// Стерео радар
  Future<void> radar(bool found, String? direction) {
    if (!found) return play('notfound');
    return play(direction == 'left' ? 'left' : direction == 'right' ? 'right' : 'center');
  }

  void dispose() => _player.dispose();
}

class _Tone {
  final double freq, start, dur, pan, vol;
  const _Tone(this.freq, this.start, this.dur, {this.pan = 0, this.vol = .5});
}
