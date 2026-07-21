import 'package:flutter/services.dart';
import 'package:flutter_live2d_ffi/live2d.dart';

import '../utils/live2d_utils.dart';

/// [NATIVE => FLUTTER]
/// Events that are sent FROM the native side.
abstract class Live2DNativeEvents {
  // life-cycle events: Live2D sdk (C++)
  static const onInitCompleted = 'onInitCompleted';
  static const onModelLoadStart = 'onModelLoadStart';
  static const onModelLoadComplete = 'onModelLoadComplete';
  static const onModelLoadError = 'onModelLoadError';
  static const onRenderStarted = 'onRenderStarted';
  static const onRenderPaused = 'onRenderPaused';
  static const onRenderResumed = 'onRenderResumed';
  static const onRenderStopped = 'onRenderStopped';
  static const onRenderDestroyed = 'onRenderDestroyed';

  // life-cycle events: native view (Android-Java, iOS-Objective-C)
  static const onSurfaceCreated = 'onSurfaceCreated';
  static const onSurfaceDestroyed = 'onSurfaceDestroyed';

  // touch events
  static const onTapModel = 'onTapModel';
  static const onTapHead = 'onTapHead';
  static const onTapBody = 'onTapBody';

  // logging
  static const onLog = 'onLog';
}

/// [NATIVE => FLUTTER]
/// Event listener for native events sent FROM the native side.
class Live2DNativeEventListener {
  final _logger = Live2DLogger();

  Live2DNativeEventListener();

  Future<dynamic> handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case Live2DNativeEvents.onInitCompleted:
        _logger.warning('Live2D initialization completed.');

        break;

      case Live2DNativeEvents.onSurfaceCreated:
        final textureId = call.arguments['textureId'] as int;

        Live2D.isNativeViewCreated.value = true;
        Live2D.textureId.value = textureId;
        break;

      case Live2DNativeEvents.onSurfaceDestroyed:
        _logger.warning('Live2D surface destroyed.');

        Live2D.isNativeViewCreated.value = false;
        Live2D.textureId.value = null;
        break;

      case Live2DNativeEvents.onModelLoadStart:
        _logger.warning('Live2D model loading started.');

        Live2D.errorMessage.value = null;
        Live2D.isModelLoading.value = true;
        break;

      case Live2DNativeEvents.onModelLoadComplete:
        _logger.warning('Live2D model loading completed.');

        Live2D.isModelLoading.value = false;
        break;

      case Live2DNativeEvents.onModelLoadError:
        _logger.severe('Live2D model loading failed.');
        Live2D.errorMessage.value = 'Native Live2D model loading failed.';
        Live2D.isModelLoading.value = false;
        break;

      case Live2DNativeEvents.onRenderStarted:
        _logger.warning('Live2D rendering started.');

        Live2D.rendererState.value = Live2DRendererState.started;
        break;

      case Live2DNativeEvents.onRenderPaused:
        _logger.warning('Live2D rendering paused.');

        Live2D.rendererState.value = Live2DRendererState.paused;
        break;

      case Live2DNativeEvents.onRenderResumed:
        _logger.warning('Live2D rendering resumed.');

        Live2D.rendererState.value = Live2DRendererState.started;
        break;

      case Live2DNativeEvents.onRenderStopped:
        _logger.warning('Live2D rendering stopped.');

        Live2D.rendererState.value = Live2DRendererState.stopped;
        break;

      case Live2DNativeEvents.onRenderDestroyed:
        _logger.warning('Live2D rendering destroyed.');

        Live2D.isNativeViewBusy = false;
        Live2D.rendererState.value = Live2DRendererState.destroyed;
        break;

      case Live2DNativeEvents.onTapModel:
        if (Live2D.onTapModel != null) {
          _logger.warning('Live2D model tapped.');

          final x = (call.arguments['x'] as num).toDouble();
          final y = (call.arguments['y'] as num).toDouble();

          Live2D.onTapModel!(x, y);
        }
        break;

      case Live2DNativeEvents.onTapHead:
        if (Live2D.onTapHead != null) {
          _logger.warning('Live2D model head tapped.');
          Live2D.onTapHead!();
        }
        break;

      case Live2DNativeEvents.onTapBody:
        if (Live2D.onTapBody != null) {
          _logger.warning('Live2D model body tapped.');
          Live2D.onTapBody!();
        }
        break;

      case Live2DNativeEvents.onLog:
        final type = call.arguments['type'] as String;
        final message = call.arguments['message'] as String;

        if (type == 'info') {
          _logger.info(message);
        } else if (type == 'warning') {
          _logger.warning(message);
        } else if (type == 'severe') {
          _logger.severe(message);
        } else {
          _logger.warning(message);
        }

        break;

      default:
        _logger.warning('Unknown method: ${call.method}');
    }
  }
}
