import 'dart:async';
import 'dart:ui';

import '../live2d.dart';
import '../utils/live2d_config.dart';

class Live2DController {
  Live2DRendererState get renderingStatus => Live2D.rendererState.value!;
  String? get errorMessage => Live2D.errorMessage.value;
  int get currentModelIndex => Live2D.nativeView.currentModelIndex;
  Live2DModel? get currentModel => Live2D.nativeView.currentModel;
  List<Live2DModel> get modelList => Live2D.nativeView.modelList;
  double get scale => Live2D.nativeView.scale;
  Offset get offset => Live2D.nativeView.offset;

  Future<void> setModelIndex({required int modelIndex}) {
    return Live2D.nativeView.setModelIndex(modelIndex);
  }

  /// Add a Live2D model to the rendering list.
  Future<void> addModel(
      {required Live2DModel model, bool showImmediately = true}) {
    return Live2D.nativeView.addModel(model, showImmediately: showImmediately);
  }

  /// [Not implemented]
  /// Remove a Live2D model from the rendering list.
  Future<void> removeModel({required Live2DModel model, int? nextModelIndex}) {
    throw UnimplementedError();
  }

  /// [Not implemented]
  /// Remove all Live2D models from the rendering list.
  Future<void> removeAllModels() {
    throw UnimplementedError();
  }

  Future<void> setScale(double? scale) {
    return Live2D.nativeView.setScale(scale);
  }

  Future<void> setOffset(Offset? offset) {
    return Live2D.nativeView.setOffset(offset);
  }

  /// Start the Live2D model animation.
  Future<void> startMotion(
      {required String motionGroup,
      required int motionIndex,
      int priority = MotionPriority.normal}) {
    return Live2D.modelController.startMotion(
        motionGroup: motionGroup, motionIndex: motionIndex, priority: priority);
  }

  /// Start the Live2D model animation randomly.
  Future<void> startRandomMotion(
      {required String motionGroup, int priority = MotionPriority.normal}) {
    return Live2D.modelController
        .startRandomMotion(motionGroup: motionGroup, priority: priority);
  }

  /// Set the Live2D model expression with the given expression ID.
  Future<void> setExpression({required String expressionId}) {
    return Live2D.modelController.setExpression(expressionId: expressionId);
  }

  /// Set the Live2D model expression randomly.
  Future<void> setRandomExpression() {
    return Live2D.modelController.setRandomExpression();
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanStart] event handler.
  /// Use global positions for position param.
  Future<void> setStartLookAt(Offset position) {
    return Live2D.modelController.setStartLookAt(position);
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanUpdate] event handler.
  /// [setStartLookAt] has to be called before this method.
  /// Use global positions for position param.
  Future<void> setMoveLookAt(Offset position) {
    return Live2D.modelController.setMoveLookAt(position);
  }

  /// Animate Live2D model look at the position.
  /// Best fit is [GestureDetector.onPanEnd] event handler.
  /// Use global positions for position param.
  Future<void> setEndLookAt(Offset position) {
    return Live2D.modelController.setEndLookAt(position);
  }
}
