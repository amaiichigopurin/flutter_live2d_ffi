import 'dart:typed_data';

import 'package:flutter_live2d_ffi/lip_sync/live2d_lip_sync_pcm_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Live2DLipSyncPcmAnalyzer', () {
    test('returns zero for empty PCM', () {
      final analyzer = Live2DLipSyncPcmAnalyzer(bitsPerSample: 16);
      expect(analyzer.calculateLipSyncVolume(Uint8List(0)), 0.0);
    });

    test('normalizes signed 16-bit little-endian PCM', () {
      final bytes = ByteData(4)
        ..setInt16(0, 32767, Endian.little)
        ..setInt16(2, -32768, Endian.little);
      final analyzer = Live2DLipSyncPcmAnalyzer(bitsPerSample: 16);

      expect(analyzer.calculateLipSyncVolume(bytes.buffer.asUint8List()),
          closeTo(1.0, 0.0001));
    });

    test('normalizes signed 32-bit little-endian PCM', () {
      final bytes = ByteData(8)
        ..setInt32(0, 2147483647, Endian.little)
        ..setInt32(4, -2147483648, Endian.little);
      final analyzer = Live2DLipSyncPcmAnalyzer(bitsPerSample: 32);

      expect(analyzer.calculateLipSyncVolume(bytes.buffer.asUint8List()),
          closeTo(1.0, 0.0001));
    });

    test('rejects incomplete samples', () {
      final analyzer = Live2DLipSyncPcmAnalyzer(bitsPerSample: 16);
      expect(
        () => analyzer.calculateLipSyncVolume(Uint8List.fromList([0])),
        throwsFormatException,
      );
    });

    test('rejects unsupported bit depths', () {
      final analyzer = Live2DLipSyncPcmAnalyzer(bitsPerSample: 24);
      expect(
        () => analyzer.calculateLipSyncVolume(Uint8List.fromList([0, 0, 0])),
        throwsArgumentError,
      );
    });
  });
}
