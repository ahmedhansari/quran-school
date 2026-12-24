import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

/// One finished recording, held in memory only.
class VoiceTake {
  const VoiceTake({required this.bytes, required this.seconds, required this.mime});
  final Uint8List bytes;
  final int seconds;
  final String mime;
}

/// The microphone, behind an interface so screens can be tested without one.
abstract class VoiceRecorder {
  /// False when the person did not allow the microphone.
  Future<bool> start();
  Future<VoiceTake?> stop();
  Future<void> cancel();
}

/// Records AAC in an m4a file in the temporary folder, reads it and deletes it at once: no student's voice stays
/// on the device after the recording stops, so there is nothing at rest to encrypt.
class RecordPluginRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();
  final _clock = Stopwatch();

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    // Low bit rate: a minute of speech stays well under the server's 2 MB limit.
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 48000, sampleRate: 22050, numChannels: 1), path: '${dir.path}/note-${const Uuid().v4()}.m4a');
    _clock
      ..reset()
      ..start();
    return true;
  }

  @override
  Future<VoiceTake?> stop() async {
    _clock.stop();
    final path = await _recorder.stop();
    if (path == null) return null;
    final file = File(path);
    final bytes = await file.readAsBytes();
    await file.delete();
    return VoiceTake(bytes: bytes, seconds: _clock.elapsed.inSeconds.clamp(1, 60), mime: 'audio/mp4');
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    final path = await _recorder.stop();
    if (path != null) await File(path).delete();
  }
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = RecordPluginRecorder();
  return recorder;
});
