import 'dart:ui';

import '../live2d.dart';
import '../utils/live2d_asset_loader.dart';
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

    this.scale = scale;

    await _bridge.nativeSetScale(this.scale);
  }

  Future<void> setOffset(Offset? offset) async {
    if (offset == null) return;

    this.offset = offset;

    await _bridge.nativeSetOffset(this.offset);
  }

  Future<void> setSurfaceSize({
    required double width,
    required double height,
    required double dpr,
  }) async {
    _width = (width * dpr * 0.65).round();
    _height = (height * dpr * 0.65).round();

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

    List<Live2DModel> loadedModels;

    try {
      loadedModels = await _assetLoader.loadAssets(models);
    } catch (e) {
      _logger.severe('Failed to load Live2D model assets: $e');
      return;
    }

    modelList.clear();

    // Check if the list has the index of -1 and fix it
    List<int> existingIndexes = [];

    for (final model in modelList) {
      if (model.index != -1) {
        existingIndexes.add(model.index);
      }
    }

    for (final model in loadedModels) {
      if (model.index == -1) {
        int newIndex = 0;
        while (existingIndexes.contains(newIndex)) {
          newIndex++;
        }
        existingIndexes.add(newIndex);
        modelList.add(model.copyWith(index: newIndex));
      } else {
        modelList.add(model);
      }
    }

    modelList.sort((a, b) => a.index.compareTo(b.index)); // resort

    currentModelIndex = 0;

    await _setModelList(currentModelIndex);
  }

  Future<void> addModel(Live2DModel model, {bool showImmediately = true}) async {
    Live2DModel loadedModel;

    try {
      loadedModel = await _assetLoader.loadModel(model);
    } catch (e) {
      _logger.severe('Failed to load Live2D model: $e');
      return;
    }

    // if the list already has a model with the same 'index', remove it first
    modelList.removeWhere((element) => element.index == loadedModel.index);
    modelList.add(model);
    modelList.sort((a, b) => a.index.compareTo(b.index)); // resort

    if (showImmediately) {
      currentModelIndex = loadedModel.index;
    } else if (currentModelIndex == -1) {
      currentModelIndex = 0;
    }

    await _setModelList(currentModelIndex);
  }

  /// Send the current model list to the native side.
  /// It will overwrite the current model list.
  /// This method will trigger the model loading process.
  Future<void> _setModelList(int modelToDisplay) async {
    final modelListString = modelList.map((e) => e.name).join(";");
    await _bridge.nativeSetModelList(modelListString, modelToDisplay);
    _logger.info('All models are set: $modelListString');
  }
}
