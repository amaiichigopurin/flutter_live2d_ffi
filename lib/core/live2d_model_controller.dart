import 'package:flutter/material.dart';

import '../core/live2d_native_bridge.dart';
import '../utils/live2d_config.dart';
import '../utils/live2d_utils.dart';

class Live2DNativeModelController {
  final Live2DNativeBridge _bridge;
  const Live2DNativeModelController(this._bridge);

  /// Load Live2D model from the path.
  /// [modelPath] is the path of the Live2D model's json file.
  /// If [priority] is less than the currently animating motion, this call will be ignored.
  Future<void> startMotion(
      {required String motionGroup,
      required int motionIndex,
      int priority = MotionPriority.normal}) async {
    await _bridge.nativeStartMotion(motionGroup, motionIndex, priority);
  }

  /// Start random motion from the motion group.
  /// [motionGroup] is shown in the Live2D model's json file.
  /// If [priority] is less than the currently animating motion, this call will be ignored.
  Future<void> startRandomMotion(
      {required String motionGroup,
      int priority = MotionPriority.normal}) async {
    await _bridge.nativeStartRandomMotion(motionGroup, priority);
  }

  /// Set expression to Live2D model.
  /// [expressionId] is shown in the Live2D model's json file.
  Future<void> setExpression({required String expressionId}) async {
    await _bridge.nativeSetExpression(expressionId);
  }

  /// Set random expression to Live2D model.
  Future<void> setRandomExpression() async {
    await _bridge.nativeSetRandomExpression();
  }

  /// Animate Live2D model's mouth to sync with the audio.
  /// Volume should be between 0.0 and 1.0.
  Future<void> setLipSyncVolume(double volume) async {
    await _bridge.nativeSetLipSyncVolume(volume);
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanStart] event handler.
  /// Use positions local to the Live2D texture.
  Future<void> setStartLookAt(Offset position) async {
    final pos = Live2DUtils.calculateLive2DPosition(position);
    await _bridge.nativeOnTouchesBegan(pos.$1, pos.$2);
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanUpdate] event handler.
  /// [setStartLookAt] has to be called before this method.
  /// Use positions local to the Live2D texture.
  Future<void> setMoveLookAt(Offset position) async {
    final pos = Live2DUtils.calculateLive2DPosition(position);
    await _bridge.nativeOnTouchesMoved(pos.$1, pos.$2);
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanEnd] event handler.
  /// Use positions local to the Live2D texture.
  Future<void> setEndLookAt(Offset position) async {
    final pos = Live2DUtils.calculateLive2DPosition(position);
    await _bridge.nativeOnTouchesEnded(pos.$1, pos.$2);
  }

  Future<void> onTapModel(Offset position) async {
    final pos = Live2DUtils.calculateLive2DPosition(position);
    await _bridge.nativeOnTouch(pos.$1, pos.$2);
  }
}
