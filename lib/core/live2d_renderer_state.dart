enum Live2DRendererState {
  none,
  initialized,
  started,
  paused,
  stopped,
  destroyed,
}

extension Live2DRendererStateExtension on Live2DRendererState {
  String get description {
    switch (this) {
      case Live2DRendererState.none:
        return 'CubismFramework is not initialized.';
      case Live2DRendererState.initialized:
        return 'CubismFramework is initialized.';
      case Live2DRendererState.started:
        return 'Live2D is being rendered by the OpenGL renderer.';
      case Live2DRendererState.paused:
        return 'Live2D rendering is paused.';
      case Live2DRendererState.stopped:
        return 'Live2D rendering is stopped.';
      case Live2DRendererState.destroyed:
        return 'Live2D renderer is released and CubismFramework is destroyed.';
    }
  }
}
