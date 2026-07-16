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
    final screenWidth = Live2D.screenWidth;
    if (screenWidth == null) throw Exception('Live2D screenWidth is not initialized.');

    final x = position.dx;
    final y = position.dy;

    // 네이티브 final result
    // 좌측 화면 끝이 -0.5, 우측 화면 끝이 0.0
    // 상단 화면 끝이 1.0, 하단 화면 끝이 0.0

    // which means...
    // screenWidth는 최종적으로 0.5
    // screenHeight는 최종적으로 1.0

    // 위와 같은 좌표를 x, y 둘다 -1 ~ 1 사이로 변환하여야 한다
    // -1 ~ 1 는 2임으로
    // 실제 화면 전체 width는 screenWidth * 4, height는 screenHeight * 2

    // correctedX 계산
    // x가 0이면 nativeX는 -0.5
    // x가 screenWidth이면 nativeX는 0
    // x가 screenWidth / 2이면 nativeX는 -0.25
    final correctedX = (x * 4) - screenWidth;

    // correctedY 계산
    // y가 0이면 nativeY는 1
    // y가 screenHeight이면 nativeY는 0
    // y가 screenHeight / 2이면 nativeY는 0.5
    final correctedY = y * 2;

    return (correctedX, correctedY);
  }

  static PlatformViewHitTestBehavior convertToPlatformViewHitTestBehavior(HitTestBehavior behavior) {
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
      notifyListeners();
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
