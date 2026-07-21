import 'dart:async';
import 'dart:ui';

import '../live2d.dart';
import 'live2d_native_bridge.dart';

class Live2DAppLifesycleListener {
  final Live2DNativeBridge _bridge;
  const Live2DAppLifesycleListener(this._bridge);

  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (Live2D.isInitialized) unawaited(_bridge.nativeOnStart());
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        if (Live2D.isInitialized) unawaited(_bridge.nativeOnPause());
        break;
      case AppLifecycleState.detached:
        unawaited(Live2D.onDisposeLive2DView());
        break;
    }
  }
}
