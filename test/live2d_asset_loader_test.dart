import 'dart:convert';
import 'dart:io';

import 'package:flutter_live2d_ffi/utils/live2d_asset_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporaryDirectory;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp('live2d_model_');
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  Future<void> writeModel(Map<String, Object?> references) async {
    await File(
            '${temporaryDirectory.path}${Platform.pathSeparator}Haru.model3.json')
        .writeAsString(jsonEncode({'FileReferences': references}));
  }

  test('accepts a model whose referenced files all exist', () async {
    await Directory(
            '${temporaryDirectory.path}${Platform.pathSeparator}textures')
        .create();
    await File('${temporaryDirectory.path}${Platform.pathSeparator}Haru.moc3')
        .writeAsBytes(const [1]);
    await File(
            '${temporaryDirectory.path}${Platform.pathSeparator}textures${Platform.pathSeparator}texture_00.png')
        .writeAsBytes(const [1]);
    await writeModel({
      'Moc': 'Haru.moc3',
      'Textures': ['textures/texture_00.png'],
    });

    await expectLater(
      Live2DAssetLoader.validateModelDirectory(
        temporaryDirectory,
        'Haru.model3.json',
      ),
      completes,
    );
  });

  test('rejects a missing referenced file before native loading', () async {
    await writeModel({
      'Moc': 'Haru.moc3',
      'Textures': ['textures/missing.png'],
    });

    await expectLater(
      Live2DAssetLoader.validateModelDirectory(
        temporaryDirectory,
        'Haru.model3.json',
      ),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('rejects references outside the model directory', () async {
    await writeModel({'Moc': '../outside.moc3'});

    await expectLater(
      Live2DAssetLoader.validateModelDirectory(
        temporaryDirectory,
        'Haru.model3.json',
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
