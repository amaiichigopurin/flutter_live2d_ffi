import 'package:flutter_live2d_ffi/live2d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Live2DView import test', () {
    expect(Live2DView, isNotNull);
  });

  test('FlutterLive2DFFI test', () {
    expect(Live2D, isNotNull);
  });
}
