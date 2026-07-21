import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_live2d_ffi/lip_sync/live2d_wav_file_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WavFileHandler', () {
    test('normalizes signed integer PCM at supported bit depths', () {
      expect(
        WavFileHandler.normalizePcmSample(16, Uint8List.fromList([0, 128]), 2),
        -1.0,
      );
      expect(
        WavFileHandler.normalizePcmSample(
            24, Uint8List.fromList([0, 0, 128]), 3),
        -1.0,
      );
      expect(
        WavFileHandler.normalizePcmSample(
            32, Uint8List.fromList([0, 0, 0, 128]), 4),
        -1.0,
      );
    });

    test('parses PCM WAV chunks and keeps samples in channel order', () async {
      final temporaryDirectory =
          await Directory.systemTemp.createTemp('live2d_wav_test_');
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final wavFile = File('${temporaryDirectory.path}/sample.wav');
      await wavFile.writeAsBytes(_mono16BitWav([32767, -32768]), flush: true);

      final handler = WavFileHandler();
      expect(handler.loadWavFile(wavFile.path), isTrue);
      expect(handler.wavFileInfo.numberOfChannels, 1);
      expect(handler.wavFileInfo.bitsPerSample, 16);
      expect(handler.wavFileInfo.samplesPerChannel, 2);
      expect(handler.getPcmData(), [closeTo(1.0, 0.0001), -1.0]);
    });

    test('rejects a truncated RIFF file without throwing', () async {
      final temporaryDirectory =
          await Directory.systemTemp.createTemp('live2d_wav_test_');
      addTearDown(() => temporaryDirectory.delete(recursive: true));
      final wavFile = File('${temporaryDirectory.path}/truncated.wav');
      await wavFile.writeAsBytes(ascii.encode('RIFF0000WAVEfmt '), flush: true);

      expect(WavFileHandler().loadWavFile(wavFile.path), isFalse);
    });
  });
}

Uint8List _mono16BitWav(List<int> samples) {
  final dataSize = samples.length * 2;
  final bytes = ByteData(44 + dataSize);
  final output = bytes.buffer.asUint8List();

  void signature(int offset, String value) {
    output.setRange(offset, offset + 4, ascii.encode(value));
  }

  signature(0, 'RIFF');
  bytes.setUint32(4, output.length - 8, Endian.little);
  signature(8, 'WAVE');
  signature(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, 8000, Endian.little);
  bytes.setUint32(28, 16000, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  signature(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);
  for (var index = 0; index < samples.length; index++) {
    bytes.setInt16(44 + index * 2, samples[index], Endian.little);
  }
  return output;
}
