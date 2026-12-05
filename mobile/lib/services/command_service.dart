import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Дауыспен басқару: батырманы басып тұрғанда микрофон жазады,
/// жібергенде аудио серверге барады, ал AI командаға айналдырады.
class CommandService {
  final AudioRecorder _rec = AudioRecorder();
  bool recording = false;

  Future<bool> start() async {
    if (!await _rec.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    await _rec.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1),
      path: '${dir.path}/command.m4a',
    );
    recording = true;
    return true;
  }

  Future<File?> stop() async {
    if (!recording) return null;
    recording = false;
    final path = await _rec.stop();
    return path == null ? null : File(path);
  }

  void dispose() => _rec.dispose();
}
