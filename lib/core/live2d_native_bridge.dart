import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

import '../live2d.dart';

/// TODO List:
/// - Implement iOS
/// - Implement Windows
/// - Implement macOS
class Live2DNativeBridge {
  Future<void> nativeOnInit(
    String nativeTempDir,
    double scale,
    Offset offset,
    bool enableHeadTap,
    bool enableBodyTap,
    bool enableDebugLog,
    bool enableDebugTouchLog,
  ) {
    throw UnimplementedError();
  }

  Future<void> nativeSetScale(double scale) {
    throw UnimplementedError();
  }

  Future<void> nativeSetOffset(Offset offset) {
    throw UnimplementedError();
  }

  Future<void> nativeSetSurfaceSize(int width, int height) {
    throw UnimplementedError();
  }

  Future<void> nativeOnStart() {
    throw UnimplementedError();
  }

  Future<void> nativeOnPause() {
    throw UnimplementedError();
  }

  Future<void> nativeOnStop() {
    throw UnimplementedError();
  }

  Future<void> nativeOnDestroy() {
    throw UnimplementedError();
  }

  Future<void> nativeSetModelList(String modelList, int modelToDisplay) {
    throw UnimplementedError();
  }

  Future<void> nativeSetModelIndex(int modelIndex) {
    throw UnimplementedError();
  }

  Future<void> nativeStartMotion(
      String motionGroup, int motionIndex, int priority) {
    throw UnimplementedError();
  }

  Future<void> nativeStartRandomMotion(String motionGroup, int priority) {
    throw UnimplementedError();
  }

  Future<void> nativeSetExpression(String expressionId) {
    throw UnimplementedError();
  }

  Future<void> nativeSetRandomExpression() {
    throw UnimplementedError();
  }

  /// 0 ~ 1
  Future<void> nativeSetLipSyncVolume(double volume) {
    throw UnimplementedError();
  }

  Future<void> nativeSetLipSync(double open, double form) {
    throw UnimplementedError();
  }

  Future<void> nativeOnTouchesBegan(double pointX, double pointY) {
    throw UnimplementedError();
  }

  Future<void> nativeOnTouchesEnded(double pointX, double pointY) {
    throw UnimplementedError();
  }

  Future<void> nativeOnTouchesMoved(double pointX, double pointY) {
    throw UnimplementedError();
  }

  Future<void> nativeOnTouch(double pointX, double pointY) {
    throw UnimplementedError();
  }
}

/// Android commands are serialized through the plugin MethodChannel and then
/// executed on the EGL render thread through JNI.
class Live2DAndroidBridge implements Live2DNativeBridge {
  const Live2DAndroidBridge();

  Future<void> _invoke(String method, [Map<String, Object?>? arguments]) {
    return Live2D.channel.invokeMethod<void>(method, arguments);
  }

  @override
  Future<void> nativeOnInit(
    String nativeTempDir,
    double scale,
    Offset offset,
    bool enableHeadTap,
    bool enableBodyTap,
    bool enableDebugLog,
    bool enableDebugTouchLog,
  ) {
    return _invoke('nativeOnInit', {
      'nativeTempDir': nativeTempDir,
      'scale': scale,
      'offsetX': offset.dx,
      'offsetY': offset.dy,
      'enableHeadTap': enableHeadTap,
      'enableBodyTap': enableBodyTap,
      'enableDebugLog': enableDebugLog,
      'enableDebugTouchLog': enableDebugTouchLog,
    });
  }

  @override
  Future<void> nativeSetScale(double scale) =>
      _invoke('nativeSetScale', {'scale': scale});

  @override
  Future<void> nativeSetOffset(Offset offset) => _invoke('nativeSetOffset', {
        'offsetX': offset.dx,
        'offsetY': offset.dy,
      });

  @override
  Future<void> nativeSetSurfaceSize(int width, int height) =>
      _invoke('nativeSetSurfaceSize', {
        'width': width,
        'height': height,
      });

  @override
  Future<void> nativeOnStart() => _invoke('nativeOnStart');

  @override
  Future<void> nativeOnPause() => _invoke('nativeOnPause');

  @override
  Future<void> nativeOnStop() => _invoke('nativeOnStop');

  @override
  Future<void> nativeOnDestroy() => _invoke('nativeOnDestroy');

  @override
  Future<void> nativeSetModelList(String modelList, int modelToDisplay) =>
      _invoke('nativeSetModelList', {
        'modelList': modelList,
        'modelToDisplay': modelToDisplay,
      });

  @override
  Future<void> nativeSetModelIndex(int modelIndex) =>
      _invoke('nativeSetModelIndex', {'modelIndex': modelIndex});

  @override
  Future<void> nativeStartMotion(
          String motionGroup, int motionIndex, int priority) =>
      _invoke('nativeStartMotion', {
        'motionGroup': motionGroup,
        'motionIndex': motionIndex,
        'priority': priority,
      });

  @override
  Future<void> nativeStartRandomMotion(String motionGroup, int priority) =>
      _invoke('nativeStartRandomMotion', {
        'motionGroup': motionGroup,
        'priority': priority,
      });

  @override
  Future<void> nativeSetExpression(String expressionId) =>
      _invoke('nativeSetExpression', {'expressionId': expressionId});

  @override
  Future<void> nativeSetRandomExpression() =>
      _invoke('nativeSetRandomExpression');

  @override
  Future<void> nativeSetLipSyncVolume(double volume) =>
      _invoke('nativeSetLipSyncVolume', {'volume': volume});

  @override
  Future<void> nativeSetLipSync(double open, double form) =>
      _invoke('nativeSetLipSync', {'open': open, 'form': form});

  @override
  Future<void> nativeOnTouchesBegan(double pointX, double pointY) =>
      _invoke('nativeOnTouchesBegan', {
        'pointX': pointX,
        'pointY': pointY,
      });

  @override
  Future<void> nativeOnTouchesEnded(double pointX, double pointY) =>
      _invoke('nativeOnTouchesEnded', {
        'pointX': pointX,
        'pointY': pointY,
      });

  @override
  Future<void> nativeOnTouchesMoved(double pointX, double pointY) =>
      _invoke('nativeOnTouchesMoved', {
        'pointX': pointX,
        'pointY': pointY,
      });

  @override
  Future<void> nativeOnTouch(double pointX, double pointY) =>
      _invoke('nativeOnTouch', {
        'pointX': pointX,
        'pointY': pointY,
      });
}

/// Kept temporarily as an ABI compatibility reference while downstream users
/// migrate to the serialized Android channel bridge above.
// ignore: unused_element
class _LegacyLive2DAndroidFfiBridge implements Live2DNativeBridge {
  static final _LegacyLive2DAndroidFfiBridge _instance =
      _LegacyLive2DAndroidFfiBridge._internal();
  factory _LegacyLive2DAndroidFfiBridge() => _instance;

  _LegacyLive2DAndroidFfiBridge._internal() {
    _nativeOnInit = _liblive2d.lookupFunction<
        Void Function(
            Pointer<Utf8>, Double, Double, Double, Int32, Int32, Int32, Int32),
        void Function(Pointer<Utf8>, double, double, double, int, int, int,
            int)>("nativeOnInit");
    _nativeSetScale =
        _liblive2d.lookupFunction<Void Function(Double), void Function(double)>(
            "nativeSetScale");
    _nativeSetOffset = _liblive2d.lookupFunction<Void Function(Double, Double),
        void Function(double, double)>("nativeSetOffset");
    _nativeOnStart = _liblive2d
        .lookupFunction<Void Function(), void Function()>("nativeOnStart");
    _nativeOnPause = _liblive2d
        .lookupFunction<Void Function(), void Function()>("nativeOnPause");
    _nativeOnStop = _liblive2d
        .lookupFunction<Void Function(), void Function()>("nativeOnStop");
    _nativeOnDestroy = _liblive2d
        .lookupFunction<Void Function(), void Function()>("nativeOnDestroy");
    _nativeSetModelList = _liblive2d.lookupFunction<
        Void Function(Pointer<Utf8>, Int32),
        void Function(Pointer<Utf8>, int)>("nativeSetModelList");
    _nativeSetModelIndex =
        _liblive2d.lookupFunction<Void Function(Int32), void Function(int)>(
            "nativeSetModelIndex");
    _nativeStartMotion = _liblive2d.lookupFunction<
        Void Function(Pointer<Utf8>, Int32, Int32),
        void Function(Pointer<Utf8>, int, int)>("nativeStartMotion");
    _nativeStartRandomMotion = _liblive2d.lookupFunction<
        Void Function(Pointer<Utf8>, Int32),
        void Function(Pointer<Utf8>, int)>("nativeStartRandomMotion");
    _nativeSetExpression = _liblive2d.lookupFunction<
        Void Function(Pointer<Utf8>),
        void Function(Pointer<Utf8>)>("nativeSetExpression");
    _nativeSetRandomExpression =
        _liblive2d.lookupFunction<Void Function(), void Function()>(
            "nativeSetRandomExpression");
    _nativeSetLipSyncVolume =
        _liblive2d.lookupFunction<Void Function(Double), void Function(double)>(
            "nativeSetLipSyncVolume");
    _nativeSetLipSync = _liblive2d.lookupFunction<Void Function(Double, Double),
        void Function(double, double)>("nativeSetLipSync");
    _nativeOnTouchesBegan = _liblive2d.lookupFunction<
        Void Function(Double, Double),
        void Function(double, double)>("nativeOnTouchesBegan");
    _nativeOnTouchesEnded = _liblive2d.lookupFunction<
        Void Function(Double, Double),
        void Function(double, double)>("nativeOnTouchesEnded");
    _nativeOnTouchesMoved = _liblive2d.lookupFunction<
        Void Function(Double, Double),
        void Function(double, double)>("nativeOnTouchesMoved");
    _nativeOnTouch = _liblive2d.lookupFunction<Void Function(Double, Double),
        void Function(double, double)>("nativeOnTouch");
  }

  // 'live2d'라는 라이브러리이지만 자동으로 이름이 'liblive2d.so'로 바뀐다.
  static DynamicLibrary get _liblive2d =>
      _liblive2dInstance ??= DynamicLibrary.open("liblive2d.so");
  static DynamicLibrary? _liblive2dInstance;

  late final void Function(
      Pointer<Utf8>, double, double, double, int, int, int, int)? _nativeOnInit;
  late final void Function(double)? _nativeSetScale;
  late final void Function(double, double)? _nativeSetOffset;
  late final void Function()? _nativeOnStart;
  late final void Function()? _nativeOnPause;
  late final void Function()? _nativeOnStop;
  late final void Function()? _nativeOnDestroy;
  late final void Function(Pointer<Utf8>, int)? _nativeSetModelList;
  late final void Function(int)? _nativeSetModelIndex;
  late final void Function(Pointer<Utf8>, int, int)? _nativeStartMotion;
  late final void Function(Pointer<Utf8>, int)? _nativeStartRandomMotion;
  late final void Function(Pointer<Utf8>)? _nativeSetExpression;
  late final void Function()? _nativeSetRandomExpression;
  late final void Function(double)? _nativeSetLipSyncVolume;
  late final void Function(double, double)? _nativeSetLipSync;
  late final void Function(double, double)? _nativeOnTouchesBegan;
  late final void Function(double, double)? _nativeOnTouchesEnded;
  late final void Function(double, double)? _nativeOnTouchesMoved;
  late final void Function(double, double)? _nativeOnTouch;

  @override
  Future<void> nativeOnInit(
    String nativeTempDir,
    double scale,
    Offset offset,
    bool enableHeadTap,
    bool enableBodyTap,
    bool enableDebugLog,
    bool enableDebugTouchLog,
  ) async {
    final ptr = nativeTempDir.toNativeUtf8();

    _nativeOnInit?.call(
      ptr,
      scale,
      offset.dx,
      offset.dy,
      enableHeadTap ? 1 : 0,
      enableBodyTap ? 1 : 0,
      enableDebugLog ? 1 : 0,
      enableDebugTouchLog ? 1 : 0,
    );

    calloc.free(ptr);
  }

  @override
  Future<void> nativeSetScale(double scale) async {
    _nativeSetScale?.call(scale);
  }

  @override
  Future<void> nativeSetOffset(Offset offset) async {
    _nativeSetOffset?.call(offset.dx, offset.dy);
  }

  @override
  Future<void> nativeSetSurfaceSize(int width, int height) async {
    return Live2D.channel.invokeMethod('nativeSetSurfaceSize', {
      'width': width,
      'height': height,
    });
  }

  @override
  Future<void> nativeOnStart() async {
    _nativeOnStart?.call();
  }

  @override
  Future<void> nativeOnPause() async {
    _nativeOnPause?.call();
  }

  @override
  Future<void> nativeOnStop() async {
    _nativeOnStop?.call();
  }

  @override
  Future<void> nativeOnDestroy() async {
    _nativeOnDestroy?.call();
  }

  @override
  Future<void> nativeSetModelList(String modelList, int modelToDisplay) async {
    final ptr = modelList.toNativeUtf8();
    _nativeSetModelList?.call(ptr, modelToDisplay);
    calloc.free(ptr);
  }

  @override
  Future<void> nativeSetModelIndex(int modelIndex) async {
    _nativeSetModelIndex?.call(modelIndex);
  }

  @override
  Future<void> nativeStartMotion(
      String motionGroup, int motionIndex, int priority) async {
    final ptr = motionGroup.toNativeUtf8();
    _nativeStartMotion?.call(ptr, motionIndex, priority);
    calloc.free(ptr);
  }

  @override
  Future<void> nativeStartRandomMotion(String motionGroup, int priority) async {
    final ptr = motionGroup.toNativeUtf8();
    _nativeStartRandomMotion?.call(ptr, priority);
    calloc.free(ptr);
  }

  @override
  Future<void> nativeSetExpression(String expressionId) async {
    final ptr = expressionId.toNativeUtf8();
    _nativeSetExpression?.call(ptr);
    calloc.free(ptr);
  }

  @override
  Future<void> nativeSetRandomExpression() async {
    _nativeSetRandomExpression?.call();
  }

  @override
  Future<void> nativeSetLipSyncVolume(double volume) async {
    _nativeSetLipSyncVolume?.call(volume);
  }

  @override
  Future<void> nativeSetLipSync(double open, double form) async {
    _nativeSetLipSync?.call(open, form);
  }

  @override
  Future<void> nativeOnTouchesBegan(double pointX, double pointY) async {
    _nativeOnTouchesBegan?.call(pointX, pointY);
  }

  @override
  Future<void> nativeOnTouchesEnded(double pointX, double pointY) async {
    _nativeOnTouchesEnded?.call(pointX, pointY);
  }

  @override
  Future<void> nativeOnTouchesMoved(double pointX, double pointY) async {
    _nativeOnTouchesMoved?.call(pointX, pointY);
  }

  @override
  Future<void> nativeOnTouch(double pointX, double pointY) async {
    _nativeOnTouch?.call(pointX, pointY);
  }
}

/// iOS (MethodChannel)
/// Flutter Method Channel 사용 (Objective-C Wrapper 필요)
/// [Live2DiOSBridge]에서 [MethodChannel]을 통해 C++ 함수 호출 [FlutterBridgeC.h]을 통해 C++ 코드 호출
/// [Live2D.dart] -> Live2DiOSBridge.dart -[MethodChannel]-> [FlutterBridgeC.h] -> [FlutterBridgeC.cpp]
class Live2DiOSBridge implements Live2DNativeBridge {
  Live2DiOSBridge();

  @override
  Future<void> nativeOnInit(
    String nativeTempDir,
    double scale,
    Offset offset,
    bool enableHeadTap,
    bool enableBodyTap,
    bool enableDebugLog,
    bool enableDebugTouchLog,
  ) {
    return Live2D.channel.invokeMethod('nativeOnInit', {
      'nativeTempDir': nativeTempDir,
      'scale': scale,
      'offsetX': offset.dx,
      'offsetY': offset.dy,
      'enableHeadTap': enableHeadTap,
      'enableBodyTap': enableBodyTap,
      'enableDebugLog': enableDebugLog,
      'enableDebugTouchLog': enableDebugTouchLog,
    });
  }

  @override
  Future<void> nativeSetScale(double scale) {
    return Live2D.channel.invokeMethod('nativeSetScale', {
      'scale': scale,
    });
  }

  @override
  Future<void> nativeSetOffset(Offset offset) {
    return Live2D.channel.invokeMethod('nativeSetOffset', {
      'offsetX': offset.dx,
      'offsetY': offset.dy,
    });
  }

  @override
  Future<void> nativeSetSurfaceSize(int width, int height) {
    return Live2D.channel.invokeMethod('nativeSetSurfaceSize', {
      'width': width,
      'height': height,
    });
  }

  @override
  Future<void> nativeOnStart() {
    return Live2D.channel.invokeMethod('nativeOnStart');
  }

  @override
  Future<void> nativeOnPause() {
    return Live2D.channel.invokeMethod('nativeOnPause');
  }

  @override
  Future<void> nativeOnStop() {
    return Live2D.channel.invokeMethod('nativeOnStop');
  }

  @override
  Future<void> nativeOnDestroy() {
    return Live2D.channel.invokeMethod('nativeOnDestroy');
  }

  @override
  Future<void> nativeSetModelList(String modelList, int modelToDisplay) {
    return Live2D.channel.invokeMethod('nativeSetModelList', {
      'modelList': modelList,
      'modelToDisplay': modelToDisplay,
    });
  }

  @override
  Future<void> nativeSetModelIndex(int modelIndex) {
    return Live2D.channel.invokeMethod('nativeSetModelIndex', {
      'modelIndex': modelIndex,
    });
  }

  @override
  Future<void> nativeStartMotion(
      String motionGroup, int motionIndex, int priority) {
    return Live2D.channel.invokeMethod('nativeStartMotion', {
      'motionGroup': motionGroup,
      'motionIndex': motionIndex,
      'priority': priority,
    });
  }

  @override
  Future<void> nativeStartRandomMotion(String motionGroup, int priority) {
    return Live2D.channel.invokeMethod('nativeStartRandomMotion', {
      'motionGroup': motionGroup,
      'priority': priority,
    });
  }

  @override
  Future<void> nativeSetExpression(String expressionId) {
    return Live2D.channel.invokeMethod('nativeSetExpression', {
      'expressionId': expressionId,
    });
  }

  @override
  Future<void> nativeSetRandomExpression() {
    return Live2D.channel.invokeMethod('nativeSetRandomExpression');
  }

  @override
  Future<void> nativeSetLipSyncVolume(double volume) {
    return Live2D.channel.invokeMethod('nativeSetLipSyncVolume', {
      'volume': volume,
    });
  }

  @override
  Future<void> nativeSetLipSync(double open, double form) {
    return Live2D.channel.invokeMethod('nativeSetLipSync', {
      'open': open,
      'form': form,
    });
  }

  @override
  Future<void> nativeOnTouchesBegan(double pointX, double pointY) {
    return Live2D.channel.invokeMethod('nativeOnTouchesBegan', {
      'pointX': pointX,
      'pointY': pointY,
    });
  }

  @override
  Future<void> nativeOnTouchesEnded(double pointX, double pointY) {
    return Live2D.channel.invokeMethod('nativeOnTouchesEnded', {
      'pointX': pointX,
      'pointY': pointY,
    });
  }

  @override
  Future<void> nativeOnTouchesMoved(double pointX, double pointY) {
    return Live2D.channel.invokeMethod('nativeOnTouchesMoved', {
      'pointX': pointX,
      'pointY': pointY,
    });
  }

  @override
  Future<void> nativeOnTouch(double pointX, double pointY) {
    return Live2D.channel.invokeMethod('nativeOnTouch', {
      'pointX': pointX,
      'pointY': pointY,
    });
  }
}
