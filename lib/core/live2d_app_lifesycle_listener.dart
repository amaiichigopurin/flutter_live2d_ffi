import 'dart:ui';

import 'live2d_native_bridge.dart';

class Live2DAppLifesycleListener {
  final Live2DNativeBridge _bridge;
  const Live2DAppLifesycleListener(this._bridge);

  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        //_bridge.nativeOnStart();
        //Live2D.nativeView.setModelIndex(Live2D.nativeView.currentModelIndex, force: true);
        break;
      case AppLifecycleState.paused:
        //_bridge.nativeOnPause();
        break;
      case AppLifecycleState.detached:
        _bridge.nativeOnStop();
        _bridge.nativeOnDestroy();
        break;
      default:
        break;
    }
  }
}
