import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../live2d.dart';
import '../utils/live2d_config.dart';
import '../utils/live2d_utils.dart';
import 'live2d_debug_widget.dart';
import 'live2d_view_layout.dart';

/// #### You can only show 1 Live2D model at a time as of now.
/// ##### Multiple models will be supported in the future.
class Live2DView extends StatefulWidget {
  /// Live2D models to be displayed.
  final List<Live2DModel> models;

  /// Live2D view controller to control the model and the model list.
  final Live2DController controller;

  /// Callback function when Live2D models are loaded.
  final VoidCallback? onLoadComplete;

  /// Hit test behavior for the platform view.
  final HitTestBehavior hitTestBehavior;

  /// Builder function for the loading state.
  final Widget Function()? loadingBuilder;

  /// Builder function for the error state.
  final Widget Function(String)? errorBuilder;

  /// Width of the Live2D surface.
  final double? width;

  /// Height of the Live2D surface.
  final double? height;

  /// Scale factor for the Live2D view.
  final double scale;

  /// This offset can be used to adjust the position of the model.
  /// #### -1 ~ 1 for x and y.
  /// - Center: x 0, y 0
  /// - Left: x -1, y 0
  /// - Right: x 1, y 0
  /// - Top: x 0, y -1
  /// - Bottom: x 0, y 1
  final Offset offset;

  const Live2DView._internal({
    super.key,
    required this.models,
    required this.controller,
    this.width,
    this.height,
    this.onLoadComplete,
    this.hitTestBehavior = HitTestBehavior.translucent,
    this.loadingBuilder,
    this.errorBuilder,
    this.scale = 1.0,
    this.offset = Offset.zero,
  });

  factory Live2DView({
    Key? key,
    required List<Live2DModel> models,
    Live2DController? controller,
    double? width,
    double? height,
    VoidCallback? onLoadComplete,
    HitTestBehavior hitTestBehavior = HitTestBehavior.translucent,
    Function(double, double)? onTapModel,
    VoidCallback? onTapHead,
    VoidCallback? onTapBody,
    Widget Function()? loadingBuilder,
    Widget Function(String)? errorBuilder,
    double scale = 1.0,
    Offset offset = Offset.zero,
    bool enableNativeDebugLog = false,
    bool enableNativeDebugTouchLog = false,
  }) {
    if (Live2D.currentView != null) {
      if (models != Live2D.nativeView.modelList) {
        // dispose the native view + renderer and create a new one
        Live2D.onDisposeLive2DView();
      } else {
        return Live2D.currentView!;
      }
    }

    final newView = Live2DView._internal(
      key: key,
      models: models,
      controller: controller ?? Live2DController(),
      width: width,
      height: height,
      onLoadComplete: onLoadComplete,
      hitTestBehavior: hitTestBehavior,
      loadingBuilder: loadingBuilder,
      errorBuilder: errorBuilder,
      scale: scale,
      offset: offset,
    );

    Live2D.onCreateLive2DView(
      view: newView,
      onTapModel: onTapModel,
      onTapHead: onTapHead,
      onTapBody: onTapBody,
      scale: scale,
      offset: offset,
      enableNativeDebugLog: enableNativeDebugLog,
      enableNativeDebugTouchLog: enableNativeDebugTouchLog,
    );

    return newView;
  }

  /// Create a Live2DView with a single Live2D model.
  factory Live2DView.single({
    required Live2DModel model,
    Live2DController? controller,
    double? width,
    double? height,
    VoidCallback? onLoadComplete,
    HitTestBehavior hitTestBehavior = HitTestBehavior.translucent,
    Function(double, double)? onTapModel,
    VoidCallback? onTapHead,
    VoidCallback? onTapBody,
    Widget Function()? loadingBuilder,
    Widget Function(String)? errorBuilder,
    double scale = 1.0,
    Offset offset = Offset.zero,
    bool enableNativeDebugLog = false,
    bool enableNativeDebugTouchLog = false,
  }) =>
      Live2DView(
        models: [model],
        controller: controller,
        width: width,
        height: height,
        onLoadComplete: onLoadComplete,
        hitTestBehavior: hitTestBehavior,
        onTapModel: onTapModel,
        onTapHead: onTapHead,
        onTapBody: onTapBody,
        loadingBuilder: loadingBuilder,
        errorBuilder: errorBuilder,
        scale: scale,
        offset: offset,
        enableNativeDebugLog: enableNativeDebugLog,
        enableNativeDebugTouchLog: enableNativeDebugTouchLog,
      );

  /// Create a Live2DView with all official Live2D sample models provided by Live2D Inc.(Cubism)
  factory Live2DView.samples({
    Live2DController? controller,
    double? width,
    double? height,
    VoidCallback? onLoadComplete,
    HitTestBehavior hitTestBehavior = HitTestBehavior.translucent,
    Function(double, double)? onTapModel,
    VoidCallback? onTapHead,
    VoidCallback? onTapBody,
    Widget Function()? loadingBuilder,
    Widget Function(String)? errorBuilder,
    double scale = 1.0,
    Offset offset = Offset.zero,
    bool enableNativeDebugLog = false,
    bool enableNativeDebugTouchLog = false,
  }) =>
      Live2DView(
        models: Live2DSamples.all,
        controller: controller,
        width: width,
        height: height,
        onLoadComplete: onLoadComplete,
        hitTestBehavior: hitTestBehavior,
        onTapModel: onTapModel,
        onTapHead: onTapHead,
        onTapBody: onTapBody,
        loadingBuilder: loadingBuilder,
        errorBuilder: errorBuilder,
        scale: scale,
        offset: offset,
        enableNativeDebugLog: enableNativeDebugLog,
        enableNativeDebugTouchLog: enableNativeDebugTouchLog,
      );

  @override
  Live2DViewState createState() => Live2DViewState();
}

class Live2DViewState extends State<Live2DView> with WidgetsBindingObserver {
  final _logger = Live2DLogger();
  final _sizeKey = GlobalKey();
  late final _platformHitTestBehavior = Live2DUtils.convertToPlatformViewHitTestBehavior(widget.hitTestBehavior);

  String? get _errorMessage => Live2D.errorMessage.value;
  set _errorMessage(String? value) => Live2D.errorMessage.value = value;

  Live2DRendererState _state = Live2DRendererState.none;
  int? _textureId;
  bool _isNativeViewCreated = false;
  bool _isModelLoading = false;
  bool _requiresSurfaceChange = false;

  @override
  void initState() {
    super.initState();

    _logger.warning('Live2DView Widget Lifecycle: initState()');

    if (widget.models.isEmpty) {
      _errorMessage = 'No Live2D models provided.';
      return;
    }

    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      Live2D.screenWidth ??= MediaQuery.of(context).size.width;
      _initLive2DView();
    });

    _isNativeViewCreated = Live2D.isNativeViewCreated.value ?? false;
    _textureId = Live2D.textureId.value;

    Live2D.textureId.stream.listen((textureId) {
      if (textureId != null && textureId != _textureId) {
        _textureId = textureId;
        if (_requiresSurfaceChange) {
          _updateNativeSurface();
          _requiresSurfaceChange = false;
        }
        _updateView();
      }
    });

    Live2D.rendererState.stream.listen((state) {
      if (state != null && state != _state) {
        _state = state;
        _updateView();
      }
    });

    Live2D.isNativeViewCreated.stream.listen((created) {
      if (created != null && created != _isNativeViewCreated) {
        _isNativeViewCreated = created;
        _updateView();
      }
    });

    Live2D.isModelLoading.stream.listen((loading) {
      if (loading != null && loading != _isModelLoading) {
        _isModelLoading = loading;

        if (_isModelLoading) {
          _updateView();
        } else {
          _onModelLoadComplete();
        }
      }
    });
  }

  Future<void> _initLive2DView() async {
    if (Live2DConfig.kDebugMode) {
      await _createNativeSurface();
      await Live2D.init();
      await _updateNativeSurface();
      await _loadLive2DModels();
    } else {
      String process = '';
      try {
        process = 'createSurfaceTexture';
        await _createNativeSurface();
        process = 'initLive2D';
        await Live2D.init();
        process = 'onSurfaceChanged';
        await _updateNativeSurface();
        process = 'loadLive2DModels';
        await _loadLive2DModels();
      } on PlatformException catch (e) {
        final errorMessage = 'Failed to $process: ${e.message}';
        _logger.severe(errorMessage);
        _errorMessage = errorMessage;
      }
    }
  }

  Future<void> _onModelLoadComplete() async {
    _textureId = null;
    _requiresSurfaceChange = true;
    _updateView();

    // This is required to prevent renderer re-initializing while disposing the current renderer due to [_createNativeSurface].
    // If this is set to true, the renderer will wait until this is set to false with [onRenderDestroyed] event.
    Live2D.isNativeViewBusy = true;

    await _createNativeSurface();
    widget.onLoadComplete?.call();
  }

  Future<void> _createNativeSurface() async {
    await Live2D.channel.invokeMethod('createSurfaceTexture');
  }

  Future<void> _updateNativeSurface() async {
    if (mounted) {
      Live2D.deviceAspectRatio = MediaQuery.of(context).size.aspectRatio;
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final width = widget.width ?? _sizeKey.currentContext?.size?.width ?? MediaQuery.of(context).size.width;
      final height = widget.height ?? _sizeKey.currentContext?.size?.height ?? MediaQuery.of(context).size.height;

      await Live2D.nativeView.setSurfaceSize(width: width, height: height, dpr: dpr);
    } else {
      await Live2D.nativeView.setSurfaceSizeWithSavedValues();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    Live2D.appLifecycleListener.didChangeAppLifecycleState(state);
  }

  void _updateView() {
    _logger.info('Live2DView Widget Lifecycle: updateView()');
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant Live2DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    //_logger.warning('Live2DView Widget Lifecycle: didUpdateWidget()');

    if (widget.scale != oldWidget.scale) {
      _logger.info('Live2DView Widget Lifecycle: didUpdateWidget() => setScales()');
      Live2D.nativeView.setScale(widget.scale);
    }

    if (widget.offset != oldWidget.offset) {
      _logger.info('Live2DView Widget Lifecycle: didUpdateWidget() => setOffsets()');
      Live2D.nativeView.setOffset(widget.offset);
    }
  }

  @override
  void dispose() {
    _logger.info('Live2DView Widget Lifecycle: dispose()');
    WidgetsBinding.instance.removeObserver(this);
    Live2D.onDisposeLive2DView(clearModels: true);
    super.dispose();
  }

  Future<void> _loadLive2DModels() async {
    int timeout = 0;

    while (!_isNativeViewCreated && timeout < Live2DConfig.kNativeViewCreationTimeoutSeconds) {
      await Future.delayed(const Duration(seconds: 1));
      timeout++;
    }

    if (!_isNativeViewCreated) {
      _errorMessage = 'Failed to create GLSurfaceView from Android Java.';
      return;
    }

    // Native view & GLContext is available now.
    // You can start loading Live2D models.
    try {
      await Live2D.nativeView.setModels(widget.models);
    } on PlatformException catch (e) {
      _errorMessage = 'Failed to load model: ${e.message}';
    }
  }

  Widget _buildLoadingWidget() {
    return Live2DViewLayout(
      child: widget.loadingBuilder != null ? widget.loadingBuilder!() : const Center(child: CircularProgressIndicator(color: Colors.white70)),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Live2DViewLayout(
      child: widget.errorBuilder?.call(message) ?? Live2DDebugWidget(text: message, width: Live2DConfig.kDebugWidgetWidth),
    );
  }

  @override
  Widget build(BuildContext context) {
    const dw = Live2DConfig.kDebugWidgetWidth;

    if (Live2DConfig.kDebugMode) {
      final sb = StringBuffer();
      bool hasError = false;
      if (_isModelLoading) {
        sb.writeln('Model is loading.');
        hasError = true;
      }
      if (!_isNativeViewCreated) {
        sb.writeln('Surface is not created.');
        hasError = true;
      }
      if (_textureId == null) {
        sb.writeln('Texture ID is null.');
        hasError = true;
      }
      if (!Live2D.isInitialized) {
        sb.writeln('Live2D is not initialized.');
        hasError = true;
      }
      if (Live2D.nativeView.modelList.isEmpty) {
        sb.writeln('Native view model list is empty.');
        hasError = true;
      }
      if (_state != Live2DRendererState.started) {
        sb.write(_state.description);
        hasError = true;
      }
      if (hasError) {
        return _buildErrorWidget(sb.toString());
      }
    } else if (_textureId == null || Live2D.nativeView.modelList.isEmpty || !_isNativeViewCreated || _isModelLoading || _state != Live2DRendererState.started) {
      return _buildLoadingWidget();
    }

    if (_state == Live2DRendererState.destroyed) {
      final errorMessage = _errorMessage ?? 'Live2D rendering destroyed.';
      return _buildErrorWidget(errorMessage);
    }

    if (_errorMessage != null && _errorMessage!.isNotEmpty) {
      return _buildErrorWidget(_errorMessage!);
    }

    if (Platform.isAndroid) {
      return Live2DViewLayout(
        child: Stack(
          children: [
            // TODO: Work in progress for gesture detection
            // GestureDetector(
            //   behavior: widget.hitTestBehavior,
            //   onTapDown: (details) {
            //     Live2D.modelController.onTapModel(details.globalPosition);
            //   },
            //   child: Texture(
            //     key: _sizeKey,
            //     textureId: _textureId!,
            //     filterQuality: FilterQuality.high,
            //   ),
            // ),
            Texture(
              key: _sizeKey,
              textureId: _textureId!,
              filterQuality: FilterQuality.high,
            ),
            if (Live2DConfig.kDebugMode) ...[
              Live2DDebugWidget(
                text: 'Texture ID: $_textureId\nStatus: ${_state.name}\nScale: ${Live2D.nativeView.scale}\n${Live2D.nativeView.offset}',
                width: dw,
              ),
            ],
          ],
        ),
      );
    }

    if (Platform.isIOS) {
      return UiKitView(
        key: ValueKey(Live2DConfig.kViewName),
        viewType: Live2DConfig.kViewName,
        creationParams: <String, dynamic>{},
        creationParamsCodec: StandardMessageCodec(),
        gestureRecognizers: _resolveGestureRecognizers(),
        hitTestBehavior: _platformHitTestBehavior,
      );
    }

    return _buildErrorWidget('Live2D is not supported on this platform.');
  }

  Set<Factory<OneSequenceGestureRecognizer>> _resolveGestureRecognizers() {
    final gestures = <Factory<OneSequenceGestureRecognizer>>{};
    // if (Live2D.isHeadTapEnabled || Live2D.isBodyTapEnabled) {
    //   gestures.add(Factory<OneSequenceGestureRecognizer>(() => TapGestureRecognizer()));
    // }
    gestures.add(Factory<OneSequenceGestureRecognizer>(() => TapGestureRecognizer()));
    return gestures;
  }
}
