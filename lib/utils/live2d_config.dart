abstract class Live2DConfig {
  static const kViewName = 'live2d_view';
  static const kChannelName = 'flutter_live2d_ffi';
  static const kNativeResPath = 'resources'; // DO NOT CHANGE THIS
  static const kNativeViewCreationTimeoutSeconds = 5;
  static const kDisposeTimeoutSeconds = 5;
  static const kDebugWidgetWidth = 240.0;

  /// When the resolution of the Live2D model is too high,
  /// it creates zigzag artifacts on the edge of the model.
  /// This factor can be used to reduce the resolution of the model.
  static const kResolutionFactor = 1.0;

  /// DebugMode shows extra information on the [Live2DView] widget.
  static const kDebugMode = false;
}

abstract class MotionPriority {
  static const int none = 0;
  static const int idle = 1;
  static const int normal = 2;
  static const int force = 3;
}
