import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../live2d.dart';
import '../utils/live2d_utils.dart';

/* 
  [just_audio] Example:
  If you are using just_audio, 
  you can use the following code snippet to get the RMS value at a specific position. 
 
  final _lipSync = Live2dLipSyncController();

  // Set a listener to [AudioPlayer.positionStream]
  player.positionStream.listen((position) {     
    // Use the position to lip sync
    _lipSync.lipSync(position);
  }); 


  // Then, before playing the audio file, set the audio file asset path or file path
  // Asset path: the audio file is in the Flutter project assets folder
  _lipSync.setAudioAsset('assets/audio/sample.mp3');

  // File path: the audio file is in the device storage
  _lipSync.setAudioFilePath('/storage/emulated/0/Music/sample.mp3');

  // Play the audio file
  player.setFilePath(filePath);
  player.play();

*/

class Live2DLipSyncController {
  /// A method channel dedicated to the lip sync
  final _methodChannel = MethodChannel('flutter_live2d_lip_sync');
  final _logger = Live2DLogger();

  bool _isStarted = false;
  bool _isDisposed = false;
  int? _activeJobId;
  static int _nextJobId = 1;
  Timer? _lipSyncThrottle;
  double _pendingLipSyncVolume = 0.0;
  int? expectedPoints; // Number of expected RMS points
  int? durationMillis; // Duration of the audio file in milliseconds
  String? errorMessage;

  List<double> sampleData = []; // Store the RMS data
  String? _tempDir;
  VoidCallback? _onComplete;

  Live2DLipSyncController() {
    _methodChannel.setMethodCallHandler((MethodCall call) async {
      if (_isDisposed || call.arguments is! Map) return;
      final arguments = Map<Object?, Object?>.from(call.arguments as Map);
      final jobId = arguments['jobId'];
      if (jobId is int && jobId != _activeJobId) return;

      switch (call.method) {
        case 'onExtractMediaFormat':
          durationMillis = arguments['durationMillis'] as int?;
          expectedPoints = arguments['expectedPoints'] as int?;
          break;

        case 'onExtractRMS':
          final rms = arguments['rms'];

          if (rms is num) {
            sampleData.add(rms.toDouble().clamp(0.0, 1.0));
          }
          break;

        case 'onExtractRMSError':
          errorMessage = arguments['message']?.toString() ??
              'Unknown RMS extraction error';
          _logger.severe(errorMessage!);
          break;

        case 'onExtractRMSComplete':
          _isStarted = false;
          _activeJobId = null;
          _onComplete?.call();
          break;

        default:
          break;
      }
    });
  }

  Future<String> setAudioAsset(String audioAssetPath,
      {VoidCallback? onComplete}) async {
    _ensureNotDisposed();
    if (_isStarted) {
      _logger.warning('Lip sync is already started');
      return '';
    }

    _onComplete = onComplete;

    final audioFilePath = await _copyAssetToSystemTempPath(audioAssetPath);
    await _startExtractRMS(audioFilePath);
    return audioFilePath;
  }

  Future<void> setAudioFilePath(String audioFilePath,
      {VoidCallback? onComplete}) async {
    _ensureNotDisposed();
    if (_isStarted) {
      _logger.warning('Lip sync is already started');
      return;
    }

    _onComplete = onComplete;

    await _startExtractRMS(audioFilePath);
  }

  Future<String> _copyAssetToSystemTempPath(String assetPath) async {
    _tempDir ??= await getTemporaryDirectory().then((dir) => dir.path);
    final tempFilePath = '$_tempDir/${assetPath.split('/').last}';

    if (await File(tempFilePath).exists()) {
      _logger.info('File already exists: $tempFilePath');
      return tempFilePath;
    }

    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    await File(tempFilePath).writeAsBytes(bytes);
    _logger.info('Copied asset to system temp path: $tempFilePath');

    return tempFilePath;
  }

  Future<void> _startExtractRMS(String audioFilePath) async {
    final file = File(audioFilePath);
    if (!await file.exists()) {
      throw ArgumentError.value(
          audioFilePath, 'audioFilePath', 'Audio file does not exist');
    }

    _isStarted = true;
    errorMessage = null;
    _activeJobId = _nextJobId++;

    expectedPoints = null;
    durationMillis = null;
    sampleData.clear();

    try {
      await _methodChannel.invokeMethod<void>('onStartExtractRMS', {
        'audioFilePath': audioFilePath,
        'jobId': _activeJobId,
      });
    } catch (_) {
      _isStarted = false;
      _activeJobId = null;
      rethrow;
    }
  }

  void lipSync(Duration position) {
    if (_isDisposed) return;
    _pendingLipSyncVolume = _getApproximatedRMS(position);
    _lipSyncThrottle ??= Timer(const Duration(milliseconds: 16), () {
      _lipSyncThrottle = null;
      if (!_isDisposed) {
        unawaited(
          Live2D.modelController.setLipSyncVolume(_pendingLipSyncVolume),
        );
      }
    });
  }

  /// You can *approximate* the RMS display based on position, but it won't be exact.
  /// But it's good enough for lip syncing.
  double _getApproximatedRMS(Duration position) {
    if (expectedPoints == null ||
        durationMillis == null ||
        sampleData.isEmpty) {
      return 0.0; // Or some default value
    }

    // Find the closest position in the cached RMS data
    //int index = (position.inMilliseconds * expectedPoints! ~/ durationMillis!).toInt();
    int index = min(
        (position.inMilliseconds * expectedPoints! ~/ durationMillis!).toInt(),
        sampleData.length - 1);

    if (index >= 0 && index < sampleData.length) {
      return sampleData[index];
    }
    return 0.0; // Or some default value
  }

  Future<void> cancel() async {
    if (!_isStarted || _activeJobId == null) return;
    final jobId = _activeJobId;
    await _methodChannel
        .invokeMethod<void>('onCancelExtractRMS', {'jobId': jobId});
    _isStarted = false;
    _activeJobId = null;
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _lipSyncThrottle?.cancel();
    _lipSyncThrottle = null;
    await cancel();
    _onComplete = null;
    _methodChannel.setMethodCallHandler(null);
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError('Live2DLipSyncController has been disposed');
    }
  }
}
