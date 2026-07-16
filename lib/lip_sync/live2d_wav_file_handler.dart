import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

// ignore: constant_identifier_names
const int INT32_MAX = 2147483647;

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
    int ret = (fileBytes![readOffset + 2] << 16) | (fileBytes![readOffset + 1] << 8) | fileBytes![readOffset];
    readOffset += 3;
    return ret;
  }

  int get32LittleEndian() {
    int ret = (fileBytes![readOffset + 3] << 24) | (fileBytes![readOffset + 2] << 16) | (fileBytes![readOffset + 1] << 8) | fileBytes![readOffset];
    readOffset += 4;
    return ret;
  }

  bool getCheckSignature(String reference) {
    if (reference.length != 4) return false;
    if (readOffset + 4 > fileSize) return false;
    String signature = String.fromCharCodes(fileBytes!.sublist(readOffset, readOffset + 4));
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
    int totalSamples = wavFileInfo.numberOfChannels * (goalOffset - _sampleOffset);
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
  static double normalizePcmSample(int bitsPerSample, Uint8List data, int dataSize) {
    int pcm32;
    switch (bitsPerSample) {
      case 8:
        if (dataSize >= 1) {
          int ret = data[0];
          pcm32 = (ret - 128) << 24;
        } else {
          pcm32 = 0;
        }
        break;
      case 16:
        if (dataSize >= 2) {
          int ret = (data[1] << 8) | data[0];
          pcm32 = ret << 16;
        } else {
          pcm32 = 0;
        }
        break;
      case 24:
        if (dataSize >= 3) {
          int ret = (data[2] << 16) | (data[1] << 8) | data[0];
          pcm32 = ret << 8;
        } else {
          pcm32 = 0;
        }
        break;
      case 32:
        if (dataSize >= 4) {
          int ret = (data[3] << 24) | (data[2] << 16) | (data[1] << 8) | data[0];
          pcm32 = ret;
        } else {
          pcm32 = 0;
        }
        break;
      default:
        pcm32 = 0;
        break;
    }
    return pcm32.toDouble() / INT32_MAX;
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
    for (int channel = 0; channel < wavFileInfo.numberOfChannels; channel++) {
      for (int sample = sampleStart; sample < sampleStart + samplesCount; sample++) {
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
    _pcmData = null;

    // Load file as bytes.
    Uint8List fileBytes;
    try {
      fileBytes = File(filePath).readAsBytesSync();
    } catch (e) {
      return false;
    }
    _byteReader.fileBytes = fileBytes;
    _byteReader.fileSize = fileBytes.length;
    _byteReader.readOffset = 0;

    if (_byteReader.fileBytes == null || _byteReader.fileSize < 4) {
      return false;
    }

    wavFileInfo.fileName = filePath;

    bool ret = false;
    do {
      // Check for "RIFF" signature.
      if (!_byteReader.getCheckSignature("RIFF")) {
        ret = false;
        break;
      }
      // Skip file size (4 bytes).
      _byteReader.get32LittleEndian();
      // Check for "WAVE" signature.
      if (!_byteReader.getCheckSignature("WAVE")) {
        ret = false;
        break;
      }
      // Check for "fmt " signature.
      if (!_byteReader.getCheckSignature("fmt ")) {
        ret = false;
        break;
      }
      // Read fmt chunk size.
      int fmtChunkSize = _byteReader.get32LittleEndian();
      // Format ID must be 1 for PCM.
      if (_byteReader.get16LittleEndian() != 1) {
        ret = false;
        break;
      }
      // Number of channels.
      wavFileInfo.numberOfChannels = _byteReader.get16LittleEndian();
      // Sampling rate.
      wavFileInfo.samplingRate = _byteReader.get32LittleEndian();
      // Average bytes per second.
      wavFileInfo.avgBytesPerSec = _byteReader.get32LittleEndian();
      // Block align.
      wavFileInfo.blockAlign = _byteReader.get16LittleEndian();
      // Bits per sample.
      wavFileInfo.bitsPerSample = _byteReader.get16LittleEndian();
      // Skip any extra fmt bytes.
      if (fmtChunkSize > 16) {
        _byteReader.readOffset += (fmtChunkSize - 16);
      }
      // Skip chunks until the "data" chunk is found.
      while (!_byteReader.getCheckSignature("data") && _byteReader.readOffset < _byteReader.fileSize) {
        int skip = _byteReader.get32LittleEndian();
        _byteReader.readOffset += skip;
      }
      if (_byteReader.readOffset >= _byteReader.fileSize) {
        ret = false;
        break;
      }
      // Read data chunk size.
      int dataChunkSize = _byteReader.get32LittleEndian();
      wavFileInfo.samplesPerChannel = (dataChunkSize * 8) ~/ (wavFileInfo.bitsPerSample * wavFileInfo.numberOfChannels);

      // Allocate the raw data buffer.
      _rawDataSize = wavFileInfo.blockAlign * wavFileInfo.samplesPerChannel;
      _rawData = Uint8List(_rawDataSize);

      // Allocate PCM data (one list per channel).
      _pcmData = List.generate(wavFileInfo.numberOfChannels, (_) => List.filled(wavFileInfo.samplesPerChannel, 0.0));

      int rawPos = 0;
      for (int sampleCount = 0; sampleCount < wavFileInfo.samplesPerChannel; sampleCount++) {
        for (int channelCount = 0; channelCount < wavFileInfo.numberOfChannels; channelCount++) {
          int bytesPerSample = wavFileInfo.bitsPerSample ~/ 8;
          for (int byteCount = 0; byteCount < bytesPerSample; byteCount++) {
            _rawData![rawPos++] = _byteReader.fileBytes![_byteReader.readOffset + byteCount];
          }
          // Get the normalized sample.
          _pcmData![channelCount][sampleCount] = getPcmSample();
        }
      }
      ret = true;
    } while (false);

    // Clear the byte reader’s file bytes.
    _byteReader.fileBytes = null;
    _byteReader.fileSize = 0;

    return ret;
  }

  /// Reads one PCM sample from the byte stream and normalizes it.
  double getPcmSample() {
    int pcm32;
    switch (wavFileInfo.bitsPerSample) {
      case 8:
        pcm32 = _byteReader.get8() - 128;
        pcm32 = pcm32 << 24;
        break;
      case 16:
        pcm32 = _byteReader.get16LittleEndian() << 16;
        break;
      case 24:
        pcm32 = _byteReader.get24LittleEndian() << 8;
        break;
      default:
        pcm32 = 0;
        break;
    }
    return pcm32.toDouble() / INT32_MAX;
  }
}
