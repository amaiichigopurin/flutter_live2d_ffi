import 'package:flutter/services.dart';
import 'package:flutter_live2d_ffi/core/live2d_native_event_listener.dart';
import 'package:flutter_live2d_ffi/live2d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final listener = Live2DNativeEventListener();

  setUp(() {
    Live2D.errorMessage.value = null;
    Live2D.isModelLoading.value = false;
  });

  test('model load start clears a stale error', () async {
    Live2D.errorMessage.value = 'old failure';

    await listener.handleNativeCall(
      const MethodCall(Live2DNativeEvents.onModelLoadStart),
    );

    expect(Live2D.errorMessage.value, isNull);
    expect(Live2D.isModelLoading.value, isTrue);
  });

  test('model load error is visible before loading becomes false', () async {
    final errorsObservedWhenLoadingStopped = <String?>[];
    final subscription = Live2D.isModelLoading.stream.listen((loading) {
      if (loading == false) {
        errorsObservedWhenLoadingStopped.add(Live2D.errorMessage.value);
      }
    });

    await listener.handleNativeCall(
      const MethodCall(Live2DNativeEvents.onModelLoadStart),
    );
    await listener.handleNativeCall(
      const MethodCall(Live2DNativeEvents.onModelLoadError),
    );
    await Future<void>.delayed(Duration.zero);

    expect(Live2D.isModelLoading.value, isFalse);
    expect(Live2D.errorMessage.value, isNotEmpty);
    expect(errorsObservedWhenLoadingStopped, [Live2D.errorMessage.value]);
    await subscription.cancel();
  });
}
