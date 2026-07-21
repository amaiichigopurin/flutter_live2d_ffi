import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/live2d_native_bridge.dart';
import '../live2d.dart';

class Live2DUtils {
  static Live2DNativeBridge createBridge() {
    if (Platform.isAndroid) {
      return Live2DAndroidBridge();
    } else if (Platform.isIOS) {
      return Live2DiOSBridge();
    } else {
      return Live2DNativeBridge();
    }
  }

  static (double x, double y) calculateLive2DPosition(Offset position) {
    if (!position.dx.isFinite || !position.dy.isFinite) {
      throw ArgumentError.value(
          position, 'position', 'Position values must be finite');
    }
    return (
      position.dx * Live2D.surfacePixelRatio,
      position.dy * Live2D.surfacePixelRatio,
    );
  }

  static PlatformViewHitTestBehavior convertToPlatformViewHitTestBehavior(
      HitTestBehavior behavior) {
    switch (behavior) {
      case HitTestBehavior.opaque:
        return PlatformViewHitTestBehavior.opaque;
      default:
        return PlatformViewHitTestBehavior.transparent;
    }
  }

  Live2DUtils._();
}

class Live2DRx<T> extends ValueNotifier<T?> {
  StreamController<T?>? _controller;

  Live2DRx([super.value]);

  Stream<T?> get stream {
    _controller ??= StreamController<T?>.broadcast();
    return _controller!.stream;
  }

  @override
  set value(T? newValue) {
    if (super.value != newValue) {
      super.value = newValue;
      _controller?.add(newValue); // 스트림에 값 추가
    }
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }
}

class Live2DLogger {
  void info(String message) {
    // ignore: avoid_print
    print('[Live2D Flutter] ${'\x1B[32m$message\x1B[0m'}');
  }

  void warning(String message) {
    // ignore: avoid_print
    print('[Live2D Flutter] ${'\x1B[33m$message\x1B[0m'}');
  }

  void severe(String message) {
    // ignore: avoid_print
    print('[Live2D Flutter] ${'\x1B[31m$message\x1B[0m'}');
  }
}
