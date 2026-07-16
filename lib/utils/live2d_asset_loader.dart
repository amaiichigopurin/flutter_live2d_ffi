import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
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
    await _copyAllFlutterAssetsInDir('packages/flutter_live2d_ffi/assets/shaders', nativeShadersPath, true);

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
    final modelName = model.name;
    final assetDir = model.assetDir;

    // Copy the Live2D model files
    String copiedModelNativePath = await _copyLive2DModelFiles(assetDir, modelName);
    logger.info("Copied Model Native Path: $copiedModelNativePath");

    // Append '/' to the end of the path if it doesn't exist
    if (!copiedModelNativePath.endsWith("/")) {
      copiedModelNativePath += "/";
    }

    return model.copyWith(nativePath: copiedModelNativePath);
  }

  Future<String> _copyLive2DModelFiles(String flutterAssetPath, String modelName) async {
    String nativeRootPath = p.join(_nativeTempDir!.path, Live2DConfig.kNativeResPath, modelName);

    // Log the target root path
    logger.info('Live2D Assets Path: $nativeRootPath');

    await _copyAllFlutterAssetsInDir(flutterAssetPath, nativeRootPath);

    return nativeRootPath;
  }

  // Copy all files in the specified directory
  Future<void> _copyAllFlutterAssetsInDir(String flutterAssetDirPath, String copyTargetDirPath, [bool overwrite = false]) async {
    // Retrieve all files in the specified directory
    List<String> fileList = await _getFlutterAssetFileList(flutterAssetDirPath);

    logger.info("Copying files from $flutterAssetDirPath to $copyTargetDirPath");
    logger.info("File List(Total ${fileList.length} files): $fileList");

    for (String assetPath in fileList) {
      // Keep the original asset path and create dirs if they don't exist
      // [replaceFirst("//", "/")] is necessary to remove the wrong path
      // [replaceFirst(flutterAssetDirPath, "")] is necessary to remove the flutterAssetDirPath
      // * Wrong path example:
      // data/user/0/com.example.flutter_live2d_ffi_example/app_flutter/live2d_models/Haru//motions/haru_g_m16.motion3.json
      final copyTargetPath = p.join(copyTargetDirPath, assetPath).replaceFirst(flutterAssetDirPath, "").replaceFirst("//", "/");

      // Skip if the file already exists
      if (!overwrite && await File(copyTargetPath).exists()) {
        continue;
      }

      try {
        // Create the target directory if it doesn't exist
        final copyTargetDir = Directory(p.dirname(copyTargetPath));
        if (!await copyTargetDir.exists()) {
          await copyTargetDir.create(recursive: true);
        }

        // Copy the file
        final data = await rootBundle.load(assetPath);
        final bytes = data.buffer.asUint8List();
        await File(copyTargetPath).writeAsBytes(bytes);

        logger.info("Copied file: $copyTargetPath");
      } catch (e) {
        logger.warning("Failed to copy file: $copyTargetPath");
        continue;
      }
    }
  }

  // Retrieve all files in the specified directory
  Future<List<String>> _getFlutterAssetFileList(String dirName) async {
    final manifestContent = await rootBundle.loadString('AssetManifest.json'); // AssetManifest.json contains all the assets
    final Map<String, dynamic> manifestMap = json.decode(manifestContent);
    return manifestMap.keys
        .where((String key) => key.startsWith(dirName)) // Filter the keys that start with the specified directory name
        .toList();
  }
}
