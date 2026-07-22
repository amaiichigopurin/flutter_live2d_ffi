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
  final Function(double, double)? onTapModel;
  final VoidCallback? onTapHead;
  final VoidCallback? onTapBody;
  final bool enableNativeDebugLog;
  final bool enableNativeDebugTouchLog;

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
    this.onTapModel,
    this.onTapHead,
    this.onTapBody,
    this.enableNativeDebugLog = false,
    this.enableNativeDebugTouchLog = false,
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
    return Live2DView._internal(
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
      onTapModel: onTapModel,
      onTapHead: onTapHead,
      onTapBody: onTapBody,
      enableNativeDebugLog: enableNativeDebugLog,
      enableNativeDebugTouchLog: enableNativeDebugTouchLog,
    );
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
  late final _platformHitTestBehavior =
      Live2DUtils.convertToPlatformViewHitTestBehavior(widget.hitTestBehavior);

  String? get _errorMessage => Live2D.errorMessage.value;
  set _errorMessage(String? value) => Live2D.errorMessage.value = value;

  Live2DRendererState _state =
      Live2D.rendererState.value ?? Live2DRendererState.none;
  int? _textureId;
  bool _isNativeViewCreated = false;
  bool _isModelLoading = Live2D.isModelLoading.value ?? false;
  bool _ownsSession = false;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Offset _lastTouchPosition = Offset.zero;

  @override
  void initState() {
    super.initState();

    _logger.warning('Live2DView Widget Lifecycle: initState()');

    if (widget.models.isEmpty) {
      _errorMessage = 'No Live2D models provided.';
      return;
    }
    if (Live2D.currentView != null && !identical(Live2D.currentView, widget)) {
      _errorMessage = 'Only one Live2DView can be mounted at a time.';
      return;
    }

    Live2D.onCreateLive2DView(
      view: widget,
      onTapModel: widget.onTapModel,
      onTapHead: widget.onTapHead,
      onTapBody: widget.onTapBody,
      scale: widget.scale,
      offset: widget.offset,
      enableNativeDebugLog: widget.enableNativeDebugLog,
      enableNativeDebugTouchLog: widget.enableNativeDebugTouchLog,
    );
    _ownsSession = true;

    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _ownsSession) unawaited(_initLive2DView());
    });

    _isNativeViewCreated = Live2D.isNativeViewCreated.value ?? false;
    _textureId = Live2D.textureId.value;

    _subscriptions.add(Live2D.textureId.stream.listen((textureId) {
      if (textureId != null && textureId != _textureId) {
        _textureId = textureId;
        _updateView();
      }
    }));

    _subscriptions.add(Live2D.rendererState.stream.listen((state) {
      if (state != null && state != _state) {
        _state = state;
        _updateView();
      }
    }));

    _subscriptions.add(Live2D.isNativeViewCreated.stream.listen((created) {
      if (created != null && created != _isNativeViewCreated) {
        _isNativeViewCreated = created;
        _updateView();
      }
    }));

    _subscriptions.add(Live2D.isModelLoading.stream.listen((loading) {
      if (loading != null && loading != _isModelLoading) {
        _isModelLoading = loading;

        if (_isModelLoading) {
          _updateView();
        } else if (_errorMessage == null || _errorMessage!.isEmpty) {
          unawaited(_onModelLoadComplete());
        } else {
          _updateView();
        }
      }
    }));
  }

  Future<void> _initLive2DView() async {
    String process = '';
    try {
      process = 'waitForPendingDisposal';
      await Live2D.waitForPendingDisposal();
      if (!mounted || !_ownsSession) return;
      process = 'createSurfaceTexture';
      await _createNativeSurface();
      if (!mounted || !_ownsSession) return;
      process = 'initLive2D';
      await Live2D.init();
      if (!mounted || !_ownsSession) return;
      process = 'onSurfaceChanged';
      await _updateNativeSurface();
      if (!mounted || !_ownsSession) return;
      process = 'loadLive2DModels';
      await _loadLive2DModels();
    } catch (error) {
      if (!mounted || !_ownsSession) return;
      final errorMessage = 'Failed to $process: $error';
      _logger.severe(errorMessage);
      _errorMessage = errorMessage;
      _updateView();
    }
  }

  Future<void> _onModelLoadComplete() async {
    if (!mounted || !_ownsSession) return;
    _updateView();
    widget.onLoadComplete?.call();
  }

  Future<void> _createNativeSurface() async {
    await Live2D.channel.invokeMethod('createSurfaceTexture');
  }

  double? _lastSurfaceW, _lastSurfaceH, _lastSurfaceDpr;

  Future<void> _updateNativeSurface() async {
    if (mounted) {
      Live2D.deviceAspectRatio = MediaQuery.of(context).size.aspectRatio;
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final width = widget.width ??
          _sizeKey.currentContext?.size?.width ??
          MediaQuery.of(context).size.width;
      final height = widget.height ??
          _sizeKey.currentContext?.size?.height ??
          MediaQuery.of(context).size.height;

      // 소프트 키보드가 오르내릴 때도 didChangeMetrics가 불리지만, 논리 크기는
      // 그대로다(resizeToAvoidBottomInset:false). 크기 변화 없는 재설정은 네이티브
      // GL 서피스를 재생성시켜 깜빡임을 유발하므로, 실제로 바뀔 때만 반영한다.
      const eps = 0.5;
      if (_lastSurfaceW != null &&
          (width - _lastSurfaceW!).abs() < eps &&
          (height - _lastSurfaceH!).abs() < eps &&
          (dpr - _lastSurfaceDpr!).abs() < 0.001) {
        return;
      }
      _lastSurfaceW = width;
      _lastSurfaceH = height;
      _lastSurfaceDpr = dpr;

      await Live2D.nativeView
          .setSurfaceSize(width: width, height: height, dpr: dpr);
    } else {
      await Live2D.nativeView.setSurfaceSizeWithSavedValues();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    Live2D.appLifecycleListener.didChangeAppLifecycleState(state);
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _ownsSession) unawaited(_updateNativeSurface());
    });
  }

  void _updateView() {
    _logger.info('Live2DView Widget Lifecycle: updateView()');
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant Live2DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ownsSession) return;
    //_logger.warning('Live2DView Widget Lifecycle: didUpdateWidget()');

    if (widget.scale != oldWidget.scale) {
      _logger.info(
          'Live2DView Widget Lifecycle: didUpdateWidget() => setScales()');
      unawaited(Live2D.nativeView.setScale(widget.scale));
    }

    if (widget.offset != oldWidget.offset) {
      _logger.info(
          'Live2DView Widget Lifecycle: didUpdateWidget() => setOffsets()');
      unawaited(Live2D.nativeView.setOffset(widget.offset));
    }
    if (widget.width != oldWidget.width || widget.height != oldWidget.height) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ownsSession) unawaited(_updateNativeSurface());
      });
    }

    Live2D.onTapModel = widget.onTapModel;
    Live2D.onTapHead = widget.onTapHead;
    Live2D.onTapBody = widget.onTapBody;
    Live2D.currentView = widget;
  }

  @override
  void dispose() {
    _logger.info('Live2DView Widget Lifecycle: dispose()');
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    if (_ownsSession) {
      _ownsSession = false;
      unawaited(
        Live2D.onDisposeLive2DView(clearModels: true, owner: widget),
      );
    }
    super.dispose();
  }

  Future<void> _loadLive2DModels() async {
    int timeout = 0;

    while (mounted &&
        _ownsSession &&
        !_isNativeViewCreated &&
        timeout < Live2DConfig.kNativeViewCreationTimeoutSeconds) {
      await Future.delayed(const Duration(seconds: 1));
      timeout++;
    }

    if (!mounted || !_ownsSession) return;
    if (!_isNativeViewCreated) {
      _errorMessage = 'Failed to create GLSurfaceView from Android Java.';
      _updateView();
      return;
    }

    // Native view & GLContext is available now.
    // You can start loading Live2D models.
    try {
      await Live2D.nativeView.setModels(widget.models);
    } catch (error) {
      _errorMessage = error is PlatformException
          ? 'Failed to load model: ${error.message}'
          : 'Failed to load model: $error';
      _updateView();
    }
  }

  Widget _buildLoadingWidget() {
    return Live2DViewLayout(
      child: widget.loadingBuilder != null
          ? widget.loadingBuilder!()
          : const Center(
              child: CircularProgressIndicator(color: Colors.white70)),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Live2DViewLayout(
      child: widget.errorBuilder?.call(message) ??
          Live2DDebugWidget(
              text: message, width: Live2DConfig.kDebugWidgetWidth),
    );
  }

  @override
  Widget build(BuildContext context) {
    const dw = Live2DConfig.kDebugWidgetWidth;

    if (_errorMessage != null && _errorMessage!.isNotEmpty) {
      return _buildErrorWidget(_errorMessage!);
    }

    if (_state == Live2DRendererState.destroyed) {
      return _buildErrorWidget('Live2D rendering destroyed.');
    }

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
    } else if (_textureId == null ||
        Live2D.nativeView.modelList.isEmpty ||
        !_isNativeViewCreated ||
        _isModelLoading ||
        _state != Live2DRendererState.started) {
      return _buildLoadingWidget();
    }

    if (Platform.isAndroid) {
      return Live2DViewLayout(
        child: Stack(
          children: [
            GestureDetector(
              behavior: widget.hitTestBehavior,
              onTapUp: (details) {
                unawaited(
                    Live2D.modelController.onTapModel(details.localPosition));
              },
              onPanStart: (details) {
                _lastTouchPosition = details.localPosition;
                unawaited(Live2D.modelController
                    .setStartLookAt(details.localPosition));
              },
              onPanUpdate: (details) {
                _lastTouchPosition = details.localPosition;
                unawaited(Live2D.modelController
                    .setMoveLookAt(details.localPosition));
              },
              onPanEnd: (_) {
                unawaited(
                    Live2D.modelController.setEndLookAt(_lastTouchPosition));
              },
              child: Texture(
                key: _sizeKey,
                textureId: _textureId!,
                filterQuality: FilterQuality.high,
              ),
            ),
            if (Live2DConfig.kDebugMode) ...[
              Live2DDebugWidget(
                text:
                    'Texture ID: $_textureId\nStatus: ${_state.name}\nScale: ${Live2D.nativeView.scale}\n${Live2D.nativeView.offset}',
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
    gestures.add(
        Factory<OneSequenceGestureRecognizer>(() => TapGestureRecognizer()));
    return gestures;
  }
}
