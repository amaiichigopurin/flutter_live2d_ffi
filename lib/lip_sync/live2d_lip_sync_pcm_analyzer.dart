import 'dart:math';
import 'dart:typed_data';

class Live2DLipSyncPcmAnalyzer {
  final int bitsPerSample; // 비트 깊이 (8, 16, 32)
  Live2DLipSyncPcmAnalyzer({required this.bitsPerSample});

  /// Calculate the volume of the PCM data (0.0 ~ 1.0).
  double calculateLipSyncVolume(Uint8List pcmData) {
    if (pcmData.isEmpty) return 0.0;

    double sum = 0.0;
    int sampleCount;

    switch (bitsPerSample) {
      case 8:
        sampleCount = pcmData.length;
        for (int i = 0; i < pcmData.length; i++) {
          int sample = pcmData[i] - 128; // 8-bit PCM은 0~255 범위이므로 중앙값(128) 보정
          sum += pow(sample.toDouble(), 2);
        }
        return sqrt(sum / sampleCount) / 128.0; // 정규화

      case 16:
        sampleCount = pcmData.length ~/ 2;
        for (int i = 0; i < pcmData.length; i += 2) {
          int sample = pcmData[i] | (pcmData[i + 1] << 8); // Little Endian 변환
          if (sample > 32767) sample -= 65536; // 부호 비트 처리 (2's complement)
          sum += pow(sample.toDouble(), 2);
        }
        return sqrt(sum / sampleCount) / 32767.0; // 정규화

      case 32:
        sampleCount = pcmData.length ~/ 4;
        for (int i = 0; i < pcmData.length; i += 4) {
          int sample = pcmData[i] | (pcmData[i + 1] << 8) | (pcmData[i + 2] << 16) | (pcmData[i + 3] << 24);
          sum += pow(sample.toDouble(), 2);
        }
        return sqrt(sum / sampleCount) / 2147483648.0; // 정규화

      default:
        throw ArgumentError("Unsupported bitsPerSample: $bitsPerSample");
    }
  }
}
