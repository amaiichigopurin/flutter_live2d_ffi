import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../live2d.dart';
import 'live2d_config.dart';
import 'live2d_utils.dart';

class Live2DAssetLoader {
  final Live2DLogger logger = Live2DLogger();
  Directory? _nativeTempDir;

  Future<String> init() async {
    _nativeTempDir ??= await getApplicationDocumentsDirectory();

    // final nativeResourcesPath = p.join(_nativeTempDir.path, 'resources'); // No longer using the default icons sdk provides
    // await _copyAllFlutterAssetsInDir('packages/flutter_live2d_ffi/assets/resources', nativeResourcesPath);

    final nativeShadersPath = p.join(_nativeTempDir!.path, 'shaders');
    await _copyAllFlutterAssetsInDir(
        'packages/flutter_live2d_ffi/assets/shaders', nativeShadersPath, true);

    return _nativeTempDir!.path;
  }

  /*   
    Flutter는 assets/ 파일을 직접 경로로 접근할 수 없으므로, 
    먼저 getApplicationDocumentsDirectory() 또는 getTemporaryDirectory()를 이용하여 
    네이티브 코드에서 접근 가능한 위치로 복사해야 합니다.   
  */
  Future<List<Live2DModel>> loadAssets(List<Live2DModel> models) async {
    List<Live2DModel> loadedModels = [];

    for (final model in models) {
      loadedModels.add(await loadModel(model));
    }

    return loadedModels;
  }

  Future<Live2DModel> loadModel(Live2DModel model) async {
    if (_nativeTempDir == null) {
      throw StateError(
          'Live2DAssetLoader.init must complete before loading models');
    }
    final modelName = model.name;
    final assetDir = model.assetDir;
    final expectedFileName = '$modelName.model3.json';
    if (model.fileName != expectedFileName) {
      throw ArgumentError.value(
        model.fileName,
        'model.fileName',
        'The native renderer requires the model file to be named '
            '$expectedFileName',
      );
    }

    // Copy the Live2D model files
    String copiedModelNativePath =
        await _copyLive2DModelFiles(assetDir, modelName);
    logger.info("Copied Model Native Path: $copiedModelNativePath");

    // Append '/' to the end of the path if it doesn't exist
    if (!copiedModelNativePath.endsWith("/")) {
      copiedModelNativePath += "/";
    }

    final modelJson = File(p.join(copiedModelNativePath, model.fileName));
    if (!await modelJson.exists()) {
      throw FileSystemException(
          'Copied model3.json was not found', modelJson.path);
    }
    await validateModelDirectory(
      Directory(copiedModelNativePath),
      model.fileName,
    );

    return model.copyWith(nativePath: copiedModelNativePath);
  }

  /// Validates every external file referenced by a Cubism model3 document
  /// before native code receives the model. This turns missing textures,
  /// motions, and other sidecar files into a deterministic Dart error instead
  /// of a native render failure.
  static Future<void> validateModelDirectory(
    Directory modelDirectory,
    String modelFileName,
  ) async {
    final modelFile = File(p.join(modelDirectory.path, modelFileName));
    if (!await modelFile.exists()) {
      throw FileSystemException('model3.json was not found', modelFile.path);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(await modelFile.readAsString());
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid Cubism model JSON in ${modelFile.path}: ${error.message}',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(
          'Cubism model JSON must contain a top-level object: ${modelFile.path}');
    }

    final references = decoded['FileReferences'];
    if (references is! Map<String, dynamic>) {
      throw FormatException(
          'Cubism model JSON is missing FileReferences: ${modelFile.path}');
    }

    final referencedPaths = <String>{};
    void addPath(Object? value) {
      if (value is String && value.isNotEmpty) referencedPaths.add(value);
    }

    for (final key in const [
      'Moc',
      'Physics',
      'Pose',
      'UserData',
      'DisplayInfo',
    ]) {
      addPath(references[key]);
    }

    final textures = references['Textures'];
    if (textures is List) {
      for (final texture in textures) {
        addPath(texture);
      }
    }

    final expressions = references['Expressions'];
    if (expressions is List) {
      for (final expression in expressions) {
        if (expression is Map) addPath(expression['File']);
      }
    }

    final motions = references['Motions'];
    if (motions is Map) {
      for (final group in motions.values) {
        if (group is! List) continue;
        for (final motion in group) {
          if (motion is Map) {
            addPath(motion['File']);
            addPath(motion['Sound']);
          }
        }
      }
    }

    final rootPath = p.canonicalize(modelDirectory.absolute.path);
    for (final reference in referencedPaths) {
      final normalizedReference = reference.replaceAll('/', p.separator);
      final resolvedPath =
          p.canonicalize(p.join(rootPath, normalizedReference));
      if (p.isAbsolute(reference) || !p.isWithin(rootPath, resolvedPath)) {
        throw FormatException(
            'Model file reference escapes its model directory: $reference');
      }
      if (!await File(resolvedPath).exists()) {
        throw FileSystemException(
          'Cubism model references a missing file: $reference',
          resolvedPath,
        );
      }
    }
  }

  Future<String> _copyLive2DModelFiles(
      String flutterAssetPath, String modelName) async {
    String nativeRootPath =
        p.join(_nativeTempDir!.path, Live2DConfig.kNativeResPath, modelName);

    // Log the target root path
    logger.info('Live2D Assets Path: $nativeRootPath');

    // 디버그 빌드에선 항상 재복사(overwrite)해서, 패키지 에셋(텍스처 등)을
    // 바꾸면 앱 삭제 없이 재빌드만으로 반영된다. 릴리즈는 기존대로 캐시.
    await _copyAllFlutterAssetsInDir(
        flutterAssetPath, nativeRootPath, kDebugMode);

    return nativeRootPath;
  }

  // Copy all files in the specified directory
  Future<void> _copyAllFlutterAssetsInDir(
      String flutterAssetDirPath, String copyTargetDirPath,
      [bool overwrite = false]) async {
    // Retrieve all files in the specified directory
    List<String> fileList = await _getFlutterAssetFileList(flutterAssetDirPath);
    if (fileList.isEmpty) {
      throw StateError('No Flutter assets found under $flutterAssetDirPath');
    }

    logger
        .info("Copying files from $flutterAssetDirPath to $copyTargetDirPath");
    logger.info("File List(Total ${fileList.length} files): $fileList");

    for (String assetPath in fileList) {
      // Keep the original asset path and create dirs if they don't exist
      // [replaceFirst("//", "/")] is necessary to remove the wrong path
      // [replaceFirst(flutterAssetDirPath, "")] is necessary to remove the flutterAssetDirPath
      // * Wrong path example:
      // data/user/0/com.example.flutter_live2d_ffi_example/app_flutter/live2d_models/Haru//motions/haru_g_m16.motion3.json
      final copyTargetPath = p
          .join(copyTargetDirPath, assetPath)
          .replaceFirst(flutterAssetDirPath, "")
          .replaceFirst("//", "/");

      // Skip if the file already exists
      if (!overwrite && await File(copyTargetPath).exists()) {
        continue;
      }

      final copyTargetDir = Directory(p.dirname(copyTargetPath));
      if (!await copyTargetDir.exists()) {
        await copyTargetDir.create(recursive: true);
      }

      final data = await rootBundle.load(assetPath);
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final targetFile = File(copyTargetPath);
      final temporaryFile = File('$copyTargetPath.tmp');
      await temporaryFile.writeAsBytes(bytes, flush: true);
      if (await targetFile.exists()) await targetFile.delete();
      await temporaryFile.rename(copyTargetPath);

      logger.info("Copied file: $copyTargetPath");
    }
  }

  // Retrieve all files in the specified directory
  Future<List<String>> _getFlutterAssetFileList(String dirName) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest
        .listAssets()
        .where((String key) => key.startsWith(
            dirName)) // Filter the keys that start with the specified directory name
        .toList()
      ..sort();
  }
}
