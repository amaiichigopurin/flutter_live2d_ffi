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

  test('serializes initialization and layout arguments for iOS', () async {
    final bridge = Live2DiOSBridge();

    await bridge.nativeOnInit(
      '/var/mobile/live2d/',
      1.2,
      const Offset(-0.15, 0.25),
      true,
      false,
      true,
      false,
    );
    await bridge.nativeSetSurfaceSize(1170, 2532);

    expect(calls[0].method, 'nativeOnInit');
    expect(calls[0].arguments, {
      'nativeTempDir': '/var/mobile/live2d/',
      'scale': 1.2,
      'offsetX': -0.15,
      'offsetY': 0.25,
      'enableHeadTap': true,
      'enableBodyTap': false,
      'enableDebugLog': true,
      'enableDebugTouchLog': false,
    });
    expect(calls[1], isA<MethodCall>());
    expect(calls[1].method, 'nativeSetSurfaceSize');
    expect(calls[1].arguments, {'width': 1170, 'height': 2532});
  });

  test('uses the unified iOS model, motion, expression and lip-sync contract',
      () async {
    final bridge = Live2DiOSBridge();

    await bridge.nativeSetModelList('Haru;Hiyori', 1);
    await bridge.nativeSetModelIndex(0);
    await bridge.nativeStartMotion('Idle', 2, 3);
    await bridge.nativeStartRandomMotion('TapBody', 2);
    await bridge.nativeSetExpression('smile');
    await bridge.nativeSetRandomExpression();
    await bridge.nativeSetLipSyncVolume(0.4);
    await bridge.nativeSetLipSync(0.6, 0.8);

    expect(calls.map((call) => call.method), [
      'nativeSetModelList',
      'nativeSetModelIndex',
      'nativeStartMotion',
      'nativeStartRandomMotion',
      'nativeSetExpression',
      'nativeSetRandomExpression',
      'nativeSetLipSyncVolume',
      'nativeSetLipSync',
    ]);
    expect(
        calls[0].arguments, {'modelList': 'Haru;Hiyori', 'modelToDisplay': 1});
    expect(calls[2].arguments,
        {'motionGroup': 'Idle', 'motionIndex': 2, 'priority': 3});
    expect(calls[4].arguments, {'expressionId': 'smile'});
    expect(calls[6].arguments, {'volume': 0.4});
    expect(calls[7].arguments, {'open': 0.6, 'form': 0.8});
  });

  test('rejects invalid lip-sync volume before crossing the bridge', () async {
    final controller = Live2DNativeModelController(Live2DiOSBridge());

    await expectLater(
      controller.setLipSyncVolume(double.negativeInfinity),
      throwsArgumentError,
    );
    await expectLater(controller.setLipSyncVolume(-0.1), throwsArgumentError);
    await expectLater(
      controller.setLipSync(open: double.nan, form: 0),
      throwsArgumentError,
    );
    await expectLater(
      controller.setLipSync(open: 0.5, form: 1.1),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
  });
}
