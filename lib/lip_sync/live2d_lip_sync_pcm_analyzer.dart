import 'dart:math';
import 'dart:typed_data';

class Live2DLipSyncPcmAnalyzer {
  final int bitsPerSample;
  Live2DLipSyncPcmAnalyzer({required this.bitsPerSample});

  /// Calculates normalized RMS volume (0.0 to 1.0) for integer PCM data.
  double calculateLipSyncVolume(Uint8List pcmData) {
    if (pcmData.isEmpty) return 0.0;

    var sum = 0.0;
    late final int sampleCount;
    final byteData = ByteData.sublistView(pcmData);

    switch (bitsPerSample) {
      case 8:
        sampleCount = pcmData.length;
        for (final byte in pcmData) {
          final sample = byte - 128;
          sum += pow(sample.toDouble(), 2);
        }
        return (sqrt(sum / sampleCount) / 128.0).clamp(0.0, 1.0);

      case 16:
        if (pcmData.length.isOdd) {
          throw const FormatException(
              '16-bit PCM data must contain complete 2-byte samples');
        }
        sampleCount = pcmData.length ~/ 2;
        for (var offset = 0; offset < pcmData.length; offset += 2) {
          final sample = byteData.getInt16(offset, Endian.little);
          sum += pow(sample.toDouble(), 2);
        }
        return (sqrt(sum / sampleCount) / 32768.0).clamp(0.0, 1.0);

      case 32:
        if (pcmData.length % 4 != 0) {
          throw const FormatException(
              '32-bit PCM data must contain complete 4-byte samples');
        }
        sampleCount = pcmData.length ~/ 4;
        for (var offset = 0; offset < pcmData.length; offset += 4) {
          final sample = byteData.getInt32(offset, Endian.little);
          sum += pow(sample.toDouble(), 2);
        }
        return (sqrt(sum / sampleCount) / 2147483648.0).clamp(0.0, 1.0);

      default:
        throw ArgumentError('Unsupported bitsPerSample: $bitsPerSample');
    }
  }
}
