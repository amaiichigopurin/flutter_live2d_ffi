import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_live2d_ffi/core/live2d_model_controller.dart';
import 'package:flutter_live2d_ffi/core/live2d_native_bridge.dart';
import 'package:flutter_live2d_ffi/live2d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Live2D.channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Live2D.channel, null);
  });

  test('serializes initialization arguments for the Android plugin', () async {
    const bridge = Live2DAndroidBridge();

    await bridge.nativeOnInit(
      '/data/live2d/',
      1.25,
      const Offset(0.1, -0.2),
      true,
      false,
      true,
      false,
    );

    expect(calls.single.method, 'nativeOnInit');
    expect(calls.single.arguments, {
      'nativeTempDir': '/data/live2d/',
      'scale': 1.25,
      'offsetX': 0.1,
      'offsetY': -0.2,
      'enableHeadTap': true,
      'enableBodyTap': false,
      'enableDebugLog': true,
      'enableDebugTouchLog': false,
    });
  });

  test('uses position indexes and typed payloads for model commands', () async {
    const bridge = Live2DAndroidBridge();

    await bridge.nativeSetModelList('Haru;Hiyori', 1);
    await bridge.nativeSetModelIndex(0);
    await bridge.nativeStartMotion('Idle', 2, 3);
    await bridge.nativeSetExpression('smile');
    await bridge.nativeSetLipSyncVolume(0.4);
    await bridge.nativeSetLipSync(0.6, -0.8);

    expect(
      calls.map((call) => call.method),
      [
        'nativeSetModelList',
        'nativeSetModelIndex',
        'nativeStartMotion',
        'nativeSetExpression',
        'nativeSetLipSyncVolume',
        'nativeSetLipSync',
      ],
    );
    expect(
        calls[0].arguments, {'modelList': 'Haru;Hiyori', 'modelToDisplay': 1});
    expect(calls[2].arguments,
        {'motionGroup': 'Idle', 'motionIndex': 2, 'priority': 3});
    expect(calls[3].arguments, {'expressionId': 'smile'});
    expect(calls[4].arguments, {'volume': 0.4});
    expect(calls[5].arguments, {'open': 0.6, 'form': -0.8});
  });

  test('rejects invalid lip-sync volume before crossing the bridge', () async {
    final controller = Live2DNativeModelController(const Live2DAndroidBridge());

    await expectLater(
      controller.setLipSyncVolume(double.nan),
      throwsArgumentError,
    );
    await expectLater(controller.setLipSyncVolume(1.1), throwsArgumentError);
    await expectLater(
      controller.setLipSync(open: 0.5, form: double.infinity),
      throwsArgumentError,
    );
    await expectLater(
      controller.setLipSync(open: -0.1, form: 0),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
  });

  test('caps the Android texture render loop at 60 fps', () {
    final source = File(
      'android/src/main/java/com/glitch9/flutter_live2d_ffi/'
      'GLSurfaceTexture/GLTextureThread.java',
    ).readAsStringSync();

    expect(
        source, contains('TARGET_FRAME_INTERVAL_NANOS = 1_000_000_000L / 60L'));
    expect(
      source,
      contains(
          'frameTimeNanos - lastFrameTimeNanos < TARGET_FRAME_INTERVAL_NANOS'),
    );
    expect(source, contains('if (renderingPaused)'));
  });
}
