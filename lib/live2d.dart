library;

import 'package:flutter/services.dart';

import 'core/live2d_app_lifesycle_listener.dart';
import 'core/live2d_model_controller.dart';
import 'core/live2d_native_event_listener.dart';
import 'core/live2d_native_view_controller.dart';
import 'live2d.dart';
import 'utils/live2d_asset_loader.dart';
import 'utils/live2d_config.dart';
import 'utils/live2d_utils.dart';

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
  static final nativeView = Live2DNativeViewController(_live2dBridge, _assetLoader);

  // state
  static var isInitialized = false;
  static var isInitalizing = false;

  // observable state
  static final rendererState = Live2DRx<Live2DRendererState>(Live2DRendererState.none);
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
  static double? screenWidth;
  static Live2DView? currentView;
  static bool _nativeDebugLogEnabled = true;
  static bool _nativeDebugTouchLogEnabled = false;

  static bool isNativeViewBusy = false;
  static int _disposeTimeout = 0;

  static Future<void> init() async {
    if (isInitialized) {
      _logger.warning('Live2D is already initialized');
      return;
    }
    if (isInitalizing) {
      _logger.warning('Live2D is already initializing');
      return;
    }
    if (isNativeViewBusy) {
      while (isNativeViewBusy) {
        if (_disposeTimeout >= Live2DConfig.kDisposeTimeoutSeconds) {
          _logger.severe('Failed to dispose Live2D view in ${Live2DConfig.kDisposeTimeoutSeconds}s');
          isNativeViewBusy = false;
          break;
        }
        _logger.warning('Waiting for Live2D view to dispose...: $_disposeTimeout');
        await Future.delayed(const Duration(seconds: 1));
        _disposeTimeout++;
      }
    }

    isInitalizing = true;

    _logger.info('Initializing Live2D...');

    final nativeTempDir = await _assetLoader.init();

    channel.setMethodCallHandler(_listener.handleNativeCall);

    try {
      await _live2dBridge.nativeOnInit(
        '$nativeTempDir/',
        nativeView.scale,
        nativeView.offset,
        onTapModel != null || onTapHead != null,
        onTapModel != null || onTapBody != null,
        _nativeDebugLogEnabled,
        _nativeDebugTouchLogEnabled,
      );
    } catch (e) {
      _logger.severe('Failed to initialize Live2D: $e');
    } finally {
      isInitialized = true;
      isInitalizing = false;
    }

    try {
      await _live2dBridge.nativeOnStart();
    } catch (e) {
      _logger.severe('Failed to start Live2D: $e');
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
    currentView = view;
    Live2D.onTapModel = onTapModel;
    Live2D.onTapHead = onTapHead;
    Live2D.onTapBody = onTapBody;
    Live2D.nativeView.scale = scale;
    Live2D.nativeView.offset = offset;
    Live2D._nativeDebugLogEnabled = enableNativeDebugLog;
    Live2D._nativeDebugTouchLogEnabled = enableNativeDebugTouchLog;
  }

  static void onDisposeLive2DView({bool clearModels = false}) async {
    if (currentView == null) {
      _logger.warning('No Live2D view to dispose');
      return;
    }

    if (isNativeViewBusy) {
      return;
    }

    isNativeViewBusy = true;

    if (clearModels) {
      nativeView.modelList.clear(); // empty the model list
    }

    rendererState.value = Live2DRendererState.none;
    currentView = null;
    isInitialized = false;

    await _live2dBridge.nativeOnStop();
    await _live2dBridge.nativeOnDestroy(); // This will lead eventually lead to => isDisposing = false;

    // isDisposing = false; // This has to be called from the native side when the renderer is completely disposed
  }
}
