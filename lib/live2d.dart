library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'core/live2d_app_lifesycle_listener.dart';
import 'core/live2d_model_controller.dart';
import 'core/live2d_native_event_listener.dart';
import 'core/live2d_native_view_controller.dart';
import 'core/live2d_renderer_state.dart';
import 'utils/live2d_asset_loader.dart';
import 'utils/live2d_config.dart';
import 'utils/live2d_utils.dart';
import 'widgets/live2d_view.dart';

export 'core/live2d_model.dart';
export 'core/live2d_renderer_state.dart';
export 'lip_sync/live2d_lip_sync_controller.dart';
export 'utils/live2d_samples.dart';
export 'widgets/live2d_controller.dart';
export 'widgets/live2d_view.dart';

class Live2D {
  static const channel = MethodChannel(Live2DConfig.kChannelName);

  static final _logger = Live2DLogger();
  static final _listener = Live2DNativeEventListener();
  static final _live2dBridge = Live2DUtils.createBridge();
  static final _assetLoader = Live2DAssetLoader();

  static final appLifecycleListener = Live2DAppLifesycleListener(_live2dBridge);
  static final modelController = Live2DNativeModelController(_live2dBridge);
  static final nativeView =
      Live2DNativeViewController(_live2dBridge, _assetLoader);

  // state
  static var isInitialized = false;
  static var isInitalizing = false;
  static var _nativeSessionCreated = false;
  static Future<void>? _initializationFuture;
  static Future<void>? _disposalFuture;

  // observable state
  static final rendererState =
      Live2DRx<Live2DRendererState>(Live2DRendererState.none);
  static final errorMessage = Live2DRx<String>();
  static final isModelLoading = Live2DRx<bool>(false);
  static final isNativeViewCreated = Live2DRx<bool>(false);

  /// * Texture ID is currently used only for Android.
  ///
  /// [GLSurfaceView] or anything that uses [View] causes memory leak on Android.
  /// The memory leak does not happen when using [PlatformViewLink] with [PlatformViewsService.initSurfaceAndroidView],
  /// which is [Hybrid Composition(https://docs.flutter.dev/platform-integration/android/platform-views#hybrid-composition)],
  /// but this method makes flutter rendering extremely slow especially when scrolling.
  ///
  /// So, as a workaround, we use Android [SurfaceTexture] with Flutter [Texture] widget.
  ///
  /// * Details about the memory leak:
  ///  1. The native view's OpenGL context interfere with the Flutter engine's rendering thread.
  ///  2. Flutter engine fails to [close()] the [ImageReader] and endlessly stacks [anon_inode:sync_file].
  ///  3. [anon_inode:sync_file] piles up until it freezes the app.
  static final textureId = Live2DRx<int>(0);

  // settings
  static Function(double, double)? onTapModel;
  static VoidCallback? onTapHead;
  static VoidCallback? onTapBody;
  static double deviceAspectRatio = 1.0;
  static double surfacePixelRatio = 1.0;
  static Live2DView? currentView;
  static bool _nativeDebugLogEnabled = true;
  static bool _nativeDebugTouchLogEnabled = false;

  static bool isNativeViewBusy = false;

  static Future<void> init() {
    final disposal = _disposalFuture;
    if (disposal != null) {
      return disposal.then((_) => init());
    }
    if (isInitialized) {
      _logger.warning('Live2D is already initialized');
      return Future.value();
    }
    final pending = _initializationFuture;
    if (pending != null) return pending;

    final operation = _initialize();
    _initializationFuture = operation;
    operation.then(
      (_) {
        if (identical(_initializationFuture, operation)) {
          _initializationFuture = null;
        }
      },
      onError: (Object _, StackTrace __) {
        if (identical(_initializationFuture, operation)) {
          _initializationFuture = null;
        }
      },
    );
    return operation;
  }

  static Future<void> waitForPendingDisposal() async {
    final disposal = _disposalFuture;
    if (disposal != null) await disposal;
  }

  /// 네이티브 GL 렌더 루프를 일시정지한다(예: 다른 화면이 Live2D를 완전히 가릴 때).
  /// 라이프사이클 pause와 동일 경로(nativeOnPause). 마지막 프레임은 텍스처에 남는다.
  static Future<void> pauseRendering() async {
    if (isInitialized) await _live2dBridge.nativeOnPause();
  }

  /// pauseRendering으로 멈춘 렌더 루프를 재개한다(nativeOnStart).
  static Future<void> resumeRendering() async {
    if (isInitialized) await _live2dBridge.nativeOnStart();
  }

  static Future<void> _initialize() async {
    final disposal = _disposalFuture;
    if (disposal != null) await disposal;

    isInitalizing = true;
    _logger.info('Initializing Live2D...');

    try {
      final nativeTempDir = await _assetLoader.init();
      channel.setMethodCallHandler(_listener.handleNativeCall);
      await _live2dBridge.nativeOnInit(
        '$nativeTempDir/',
        nativeView.scale,
        nativeView.offset,
        onTapModel != null || onTapHead != null,
        onTapModel != null || onTapBody != null,
        _nativeDebugLogEnabled,
        _nativeDebugTouchLogEnabled,
      );
      _nativeSessionCreated = true;
      await _live2dBridge.nativeOnStart();
      isInitialized = true;
      isNativeViewBusy = false;
    } catch (error) {
      isInitialized = false;
      if (_nativeSessionCreated) {
        try {
          await _live2dBridge.nativeOnStop();
        } catch (cleanupError) {
          _logger.warning(
              'Failed to stop a partially initialized Live2D session: $cleanupError');
        }
        try {
          await _live2dBridge.nativeOnDestroy();
        } catch (cleanupError) {
          _logger.warning(
              'Failed to destroy a partially initialized Live2D session: $cleanupError');
        } finally {
          _nativeSessionCreated = false;
        }
      }
      _logger.severe('Failed to initialize Live2D: $error');
      rethrow;
    } finally {
      isInitalizing = false;
    }
  }

  static void onCreateLive2DView({
    required Live2DView view,
    Function(double, double)? onTapModel,
    VoidCallback? onTapHead,
    VoidCallback? onTapBody,
    double scale = 1.0,
    Offset offset = Offset.zero,
    bool enableNativeDebugLog = false,
    bool enableNativeDebugTouchLog = false,
  }) {
    // Surface creation can synchronously emit native events on both Android
    // and iOS, so install the handler before createSurfaceTexture is invoked.
    channel.setMethodCallHandler(_listener.handleNativeCall);
    errorMessage.value = null;
    isModelLoading.value = false;
    isNativeViewCreated.value = false;
    rendererState.value = Live2DRendererState.none;
    textureId.value = null;
    currentView = view;
    Live2D.onTapModel = onTapModel;
    Live2D.onTapHead = onTapHead;
    Live2D.onTapBody = onTapBody;
    Live2D.nativeView.scale = scale;
    Live2D.nativeView.offset = offset;
    Live2D._nativeDebugLogEnabled = enableNativeDebugLog;
    Live2D._nativeDebugTouchLogEnabled = enableNativeDebugTouchLog;
  }

  static Future<void> onDisposeLive2DView({
    bool clearModels = false,
    Live2DView? owner,
  }) {
    if (owner != null && !identical(currentView, owner)) {
      return Future.value();
    }

    currentView = null;
    onTapModel = null;
    onTapHead = null;
    onTapBody = null;

    final pending = _disposalFuture;
    if (pending != null) return pending;

    final operation = _dispose(clearModels: clearModels);
    _disposalFuture = operation;
    operation.then(
      (_) {
        if (identical(_disposalFuture, operation)) _disposalFuture = null;
      },
      onError: (Object _, StackTrace __) {
        if (identical(_disposalFuture, operation)) _disposalFuture = null;
      },
    );
    return operation;
  }

  static Future<void> _dispose({required bool clearModels}) async {
    isNativeViewBusy = true;

    final initialization = _initializationFuture;
    if (initialization != null) {
      try {
        await initialization;
      } catch (_) {
        // Initialization already restored its state; disposal still clears Dart state.
      }
    }

    if (clearModels) {
      nativeView.modelList.clear();
    }

    rendererState.value = Live2DRendererState.none;
    errorMessage.value = null;
    isModelLoading.value = false;
    isNativeViewCreated.value = false;
    textureId.value = null;
    try {
      if (_nativeSessionCreated || isInitialized) {
        try {
          await _live2dBridge.nativeOnStop();
        } finally {
          await _live2dBridge.nativeOnDestroy();
        }
      }
    } finally {
      _nativeSessionCreated = false;
      isInitialized = false;
      isInitalizing = false;
      isNativeViewBusy = false;
    }
  }
}
