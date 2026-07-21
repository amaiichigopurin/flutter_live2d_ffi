import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

class WavFileInfo {
  String fileName = "";
  int numberOfChannels = 0;
  int bitsPerSample = 0;
  int samplingRate = 0;
  int samplesPerChannel = 0;
  int avgBytesPerSec = 0;
  int blockAlign = 0;
}

class ByteReader {
  Uint8List? fileBytes;
  int fileSize = 0;
  int readOffset = 0;

  int get8() {
    int ret = fileBytes![readOffset];
    readOffset++;
    return ret;
  }

  int get16LittleEndian() {
    int ret = (fileBytes![readOffset + 1] << 8) | fileBytes![readOffset];
    readOffset += 2;
    return ret;
  }

  int get24LittleEndian() {
    int ret = (fileBytes![readOffset + 2] << 16) |
        (fileBytes![readOffset + 1] << 8) |
        fileBytes![readOffset];
    readOffset += 3;
    return ret;
  }

  int get32LittleEndian() {
    int ret = (fileBytes![readOffset + 3] << 24) |
        (fileBytes![readOffset + 2] << 16) |
        (fileBytes![readOffset + 1] << 8) |
        fileBytes![readOffset];
    readOffset += 4;
    return ret;
  }

  bool getCheckSignature(String reference) {
    if (reference.length != 4) return false;
    if (readOffset + 4 > fileSize) return false;
    String signature =
        String.fromCharCodes(fileBytes!.sublist(readOffset, readOffset + 4));
    readOffset += 4;
    return signature == reference;
  }
}

class WavFileHandler {
  WavFileInfo wavFileInfo = WavFileInfo();

  Uint8List? _rawData;
  int _rawDataSize = 0;
  List<List<double>>? _pcmData;
  int _sampleOffset = 0;
  double _lastRms = 0.0;
  double _userTimeSeconds = 0.0;
  final ByteReader _byteReader = ByteReader();

  WavFileHandler();

  /// Updates the internal state based on delta time.
  /// Returns true if updated, false if no more data is available.
  bool update(double deltaTimeSeconds) {
    if (_pcmData == null || _sampleOffset >= wavFileInfo.samplesPerChannel) {
      _lastRms = 0.0;
      return false;
    }

    _userTimeSeconds += deltaTimeSeconds;
    int goalOffset = (_userTimeSeconds * wavFileInfo.samplingRate).toInt();
    if (goalOffset > wavFileInfo.samplesPerChannel) {
      goalOffset = wavFileInfo.samplesPerChannel;
    }

    double rms = 0.0;
    for (int channel = 0; channel < wavFileInfo.numberOfChannels; channel++) {
      for (int sample = _sampleOffset; sample < goalOffset; sample++) {
        double pcm = _pcmData![channel][sample];
        rms += pcm * pcm;
      }
    }
    int totalSamples =
        wavFileInfo.numberOfChannels * (goalOffset - _sampleOffset);
    if (totalSamples <= 0) {
      _lastRms = 0.0;
      return true;
    }
    rms = sqrt(rms / totalSamples);

    _lastRms = rms;
    _sampleOffset = goalOffset;
    return true;
  }

  /// Starts loading the WAV file from [filePath].
  void start(String filePath) {
    if (!loadWavFile(filePath)) {
      return;
    }
    _sampleOffset = 0;
    _userTimeSeconds = 0.0;
    _lastRms = 0.0;
  }

  /// Returns the last computed RMS value.
  double get rms => _lastRms;

  /// Returns the WAV file information.
  WavFileInfo getWavFileInfo() => wavFileInfo;

  /// Returns the raw (un-normalized) data.
  Uint8List? get rawData => _rawData;

  /// Returns the size of the raw data.
  int get rawDataSize => _rawDataSize;

  /// Returns the normalized PCM data as a flattened list.
  List<double> getPcmData() {
    List<double> buffer = [];
    if (_pcmData == null) return buffer;
    for (int sample = 0; sample < wavFileInfo.samplesPerChannel; sample++) {
      for (int channel = 0; channel < wavFileInfo.numberOfChannels; channel++) {
        buffer.add(_pcmData![channel][sample]);
      }
    }
    return buffer;
  }

  /// Returns the normalized PCM data for the specified [useChannel].
  List<double> getPcmDataChannel(int useChannel) {
    List<double> channelData = [];
    if (_pcmData == null || useChannel < 0 || useChannel >= _pcmData!.length) {
      return channelData;
    }
    for (int sample = 0; sample < wavFileInfo.samplesPerChannel; sample++) {
      channelData.add(_pcmData![useChannel][sample]);
    }
    return channelData;
  }

  /// Static helper to normalize a PCM sample given [bitsPerSample],
  /// [data] and its [dataSize].
  static double normalizePcmSample(
      int bitsPerSample, Uint8List data, int dataSize) {
    if (dataSize < 0 || dataSize > data.length) {
      throw RangeError.range(dataSize, 0, data.length, 'dataSize');
    }
    final bytes = ByteData.sublistView(data, 0, dataSize);
    switch (bitsPerSample) {
      case 8:
        if (dataSize < 1) return 0.0;
        return ((data[0] - 128) / 128.0).clamp(-1.0, 1.0);
      case 16:
        if (dataSize < 2) return 0.0;
        return (bytes.getInt16(0, Endian.little) / 32768.0).clamp(-1.0, 1.0);
      case 24:
        if (dataSize < 3) return 0.0;
        var sample = data[0] | (data[1] << 8) | (data[2] << 16);
        if ((sample & 0x800000) != 0) sample -= 0x1000000;
        return (sample / 8388608.0).clamp(-1.0, 1.0);
      case 32:
        if (dataSize < 4) return 0.0;
        return (bytes.getInt32(0, Endian.little) / 2147483648.0)
            .clamp(-1.0, 1.0);
      default:
        throw ArgumentError.value(bitsPerSample, 'bitsPerSample',
            'Supported values are 8, 16, 24, and 32');
    }
  }

  /// Returns the RMS value computed at a specific [timeInSeconds].
  double getRmsAtTime(double timeInSeconds) {
    if (_pcmData == null || wavFileInfo.samplingRate == 0) {
      return 0.0;
    }
    int sampleStart = (timeInSeconds * wavFileInfo.samplingRate).toInt();
    if (sampleStart >= wavFileInfo.samplesPerChannel) {
      return 0.0;
    }
    double rms = 0.0;
    int samplesCount = wavFileInfo.samplingRate ~/ 10;
    final sampleEnd = min(
      sampleStart + samplesCount,
      wavFileInfo.samplesPerChannel,
    );
    samplesCount = sampleEnd - sampleStart;
    if (samplesCount <= 0) return 0.0;
    for (int channel = 0; channel < wavFileInfo.numberOfChannels; channel++) {
      for (int sample = sampleStart; sample < sampleEnd; sample++) {
        double pcm = _pcmData![channel][sample];
        rms += pcm * pcm;
      }
    }
    rms = sqrt(rms / (wavFileInfo.numberOfChannels * samplesCount));
    return rms;
  }

  /// Loads the WAV file from the given [filePath].
  bool loadWavFile(String filePath) {
    // Reset any previously loaded data.
    _rawData = null;
    _rawDataSize = 0;
    _pcmData = null;
    wavFileInfo = WavFileInfo();

    // Load file as bytes.
    Uint8List fileBytes;
    try {
      fileBytes = File(filePath).readAsBytesSync();
    } catch (e) {
      return false;
    }
    if (fileBytes.length < 12) {
      return false;
    }
    final bytes = ByteData.sublistView(fileBytes);
    String signature(int offset) =>
        String.fromCharCodes(fileBytes.sublist(offset, offset + 4));
    if (signature(0) != 'RIFF' || signature(8) != 'WAVE') return false;

    WavFileInfo? parsedInfo;
    int? dataOffset;
    int? dataSize;
    var offset = 12;
    while (offset + 8 <= fileBytes.length) {
      final chunkId = signature(offset);
      final chunkSize = bytes.getUint32(offset + 4, Endian.little);
      final chunkDataOffset = offset + 8;
      if (chunkDataOffset + chunkSize > fileBytes.length) return false;

      if (chunkId == 'fmt ') {
        if (chunkSize < 16) return false;
        final audioFormat = bytes.getUint16(chunkDataOffset, Endian.little);
        if (audioFormat != 1) return false;

        final info = WavFileInfo()
          ..fileName = filePath
          ..numberOfChannels =
              bytes.getUint16(chunkDataOffset + 2, Endian.little)
          ..samplingRate = bytes.getUint32(chunkDataOffset + 4, Endian.little)
          ..avgBytesPerSec = bytes.getUint32(chunkDataOffset + 8, Endian.little)
          ..blockAlign = bytes.getUint16(chunkDataOffset + 12, Endian.little)
          ..bitsPerSample =
              bytes.getUint16(chunkDataOffset + 14, Endian.little);
        final bytesPerSample = info.bitsPerSample ~/ 8;
        if (info.numberOfChannels <= 0 ||
            info.samplingRate <= 0 ||
            !const {8, 16, 24, 32}.contains(info.bitsPerSample) ||
            info.blockAlign != info.numberOfChannels * bytesPerSample) {
          return false;
        }
        parsedInfo = info;
      } else if (chunkId == 'data') {
        dataOffset = chunkDataOffset;
        dataSize = chunkSize;
      }

      offset = chunkDataOffset + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    if (parsedInfo == null || dataOffset == null || dataSize == null) {
      return false;
    }
    final info = parsedInfo;
    final usableDataSize = dataSize - (dataSize % info.blockAlign);
    if (usableDataSize <= 0) return false;

    info.samplesPerChannel = usableDataSize ~/ info.blockAlign;
    wavFileInfo = info;
    _rawData = Uint8List.fromList(
        fileBytes.sublist(dataOffset, dataOffset + usableDataSize));
    _rawDataSize = usableDataSize;
    _pcmData = List.generate(
      info.numberOfChannels,
      (_) => List<double>.filled(info.samplesPerChannel, 0.0),
    );

    final bytesPerSample = info.bitsPerSample ~/ 8;
    for (var sample = 0; sample < info.samplesPerChannel; sample++) {
      for (var channel = 0; channel < info.numberOfChannels; channel++) {
        final sampleOffset =
            sample * info.blockAlign + channel * bytesPerSample;
        final sampleBytes = Uint8List.sublistView(
          _rawData!,
          sampleOffset,
          sampleOffset + bytesPerSample,
        );
        _pcmData![channel][sample] = normalizePcmSample(
          info.bitsPerSample,
          sampleBytes,
          bytesPerSample,
        );
      }
    }
    return true;
  }

  /// Reads one PCM sample from the byte stream and normalizes it.
  double getPcmSample() {
    final bytesPerSample = wavFileInfo.bitsPerSample ~/ 8;
    final fileBytes = _byteReader.fileBytes;
    if (fileBytes == null ||
        bytesPerSample <= 0 ||
        _byteReader.readOffset + bytesPerSample > fileBytes.length) {
      return 0.0;
    }
    final sample = Uint8List.sublistView(
      fileBytes,
      _byteReader.readOffset,
      _byteReader.readOffset + bytesPerSample,
    );
    _byteReader.readOffset += bytesPerSample;
    return normalizePcmSample(
        wavFileInfo.bitsPerSample, sample, bytesPerSample);
  }
}
