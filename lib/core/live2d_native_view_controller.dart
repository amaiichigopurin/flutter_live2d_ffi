import 'dart:ui';

import '../live2d.dart';
import '../utils/live2d_asset_loader.dart';
import '../utils/live2d_config.dart';
import '../utils/live2d_utils.dart';
import 'live2d_native_bridge.dart';

class Live2DNativeViewController {
  final Live2DNativeBridge _bridge;
  final Live2DAssetLoader _assetLoader;

  Live2DNativeViewController(this._bridge, this._assetLoader);

  final _logger = Live2DLogger();

  double scale = 1.0;
  Offset offset = Offset.zero;

  int? _width;
  int? _height;

  final List<Live2DModel> modelList = [];
  int currentModelIndex = -1;
  Live2DModel? get currentModel {
    if (currentModelIndex == -1) return null;
    try {
      return modelList[currentModelIndex];
    } catch (e) {
      return null;
    }
  }

  Future<void> setScale(double? scale) async {
    if (scale == null) return;
    if (!scale.isFinite || scale <= 0) {
      throw ArgumentError.value(
          scale, 'scale', 'Scale must be finite and greater than zero');
    }

    this.scale = scale;

    await _bridge.nativeSetScale(this.scale);
  }

  Future<void> setOffset(Offset? offset) async {
    if (offset == null) return;
    if (!offset.dx.isFinite || !offset.dy.isFinite) {
      throw ArgumentError.value(
          offset, 'offset', 'Offset values must be finite');
    }

    this.offset = offset;

    await _bridge.nativeSetOffset(this.offset);
  }

  Future<void> setSurfaceSize({
    required double width,
    required double height,
    required double dpr,
  }) async {
    if (!width.isFinite ||
        !height.isFinite ||
        !dpr.isFinite ||
        width <= 0 ||
        height <= 0 ||
        dpr <= 0) {
      throw ArgumentError(
          'Surface width, height, and DPR must be finite positive values');
    }
    _width =
        (width * dpr * Live2DConfig.kResolutionFactor).round().clamp(1, 8192);
    _height =
        (height * dpr * Live2DConfig.kResolutionFactor).round().clamp(1, 8192);
    Live2D.surfacePixelRatio = dpr * Live2DConfig.kResolutionFactor;

    await _bridge.nativeSetSurfaceSize(_width!, _height!);
  }

  Future<void> setSurfaceSizeWithSavedValues() async {
    if (_width == null || _height == null) {
      _logger.warning('setSurfaceSize must be called first');
      return;
    }

    await _bridge.nativeSetSurfaceSize(_width!, _height!);
  }

  /// Set the model index to display.
  /// The model must be loaded before calling this method.
  /// This method will trigger the model loading process.
  Future<void> setModelIndex(int modelIndex, {bool force = false}) async {
    if (Live2D.isModelLoading.value == true) {
      _logger.warning('Model is still loading');
      return;
    }

    _logger.info('Setting model index: $modelIndex');
    if (modelIndex == -1) return;

    if (modelIndex < 0 || modelIndex >= modelList.length) {
      _logger.severe('Invalid model index: $modelIndex');
      return;
    }
    if (!force && currentModelIndex == modelIndex) {
      _logger.warning('Model index is already set: $modelIndex');
      return;
    }
    currentModelIndex = modelIndex;
    await _bridge.nativeSetModelIndex(modelIndex);
  }

  /// Load Live2D model from asset path
  Future<void> setModels(List<Live2DModel> models) async {
    if (Live2D.isModelLoading.value == true) {
      _logger.warning('Model is still loading');
      return;
    }

    if (models.isEmpty) {
      throw ArgumentError.value(
          models, 'models', 'At least one model is required');
    }
    final duplicateNames = <String>{};
    final seenNames = <String>{};
    for (final model in models) {
      if (!seenNames.add(model.name)) duplicateNames.add(model.name);
    }
    if (duplicateNames.isNotEmpty) {
      throw ArgumentError(
          'Duplicate model names are not supported: ${duplicateNames.join(', ')}');
    }

    List<Live2DModel> loadedModels;

    try {
      loadedModels = await _assetLoader.loadAssets(models);
    } catch (e) {
      _logger.severe('Failed to load Live2D model assets: $e');
      rethrow;
    }

    modelList
      ..clear()
      ..addAll([
        for (var position = 0; position < loadedModels.length; position++)
          loadedModels[position].copyWith(index: position),
      ]);

    currentModelIndex = 0;

    await _setModelList(currentModelIndex);
  }

  Future<void> addModel(Live2DModel model,
      {bool showImmediately = true}) async {
    Live2DModel loadedModel;

    try {
      loadedModel = await _assetLoader.loadModel(model);
    } catch (e) {
      _logger.severe('Failed to load Live2D model: $e');
      rethrow;
    }

    final existingPosition =
        modelList.indexWhere((element) => element.name == loadedModel.name);
    final requestedPosition = loadedModel.index;
    if (existingPosition >= 0) {
      modelList[existingPosition] = loadedModel;
    } else if (requestedPosition >= 0 &&
        requestedPosition <= modelList.length) {
      modelList.insert(requestedPosition, loadedModel);
    } else {
      modelList.add(loadedModel);
    }

    final normalizedModels = <Live2DModel>[
      for (var position = 0; position < modelList.length; position++)
        modelList[position].copyWith(index: position),
    ];
    modelList
      ..clear()
      ..addAll(normalizedModels);

    final loadedPosition =
        modelList.indexWhere((element) => element.name == loadedModel.name);

    if (showImmediately) {
      currentModelIndex = loadedPosition;
    } else if (currentModelIndex == -1) {
      currentModelIndex = 0;
    }

    await _setModelList(currentModelIndex);
  }

  /// Send the current model list to the native side.
  /// It will overwrite the current model list.
  /// This method will trigger the model loading process.
  Future<void> _setModelList(int modelToDisplay) async {
    if (modelList.isEmpty ||
        modelToDisplay < 0 ||
        modelToDisplay >= modelList.length) {
      throw StateError(
          'Cannot send an empty model list or invalid display index to native');
    }
    final modelListString = modelList.map((e) => e.name).join(";");
    await _bridge.nativeSetModelList(modelListString, modelToDisplay);
    _logger.info('All models are set: $modelListString');
  }
}
