import 'package:flutter_live2d_ffi/live2d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Live2DModel.fromAssetPath', () {
    test('preserves the requested list index and parses model metadata', () {
      final model = Live2DModel.fromAssetPath(
        'assets/models/Haru/Haru.model3.json',
        index: 3,
      );

      expect(model.index, 3);
      expect(model.name, 'Haru');
      expect(model.fileName, 'Haru.model3.json');
      expect(model.assetDir, 'assets/models/Haru');
    });

    test('normalizes Windows path separators', () {
      final model = Live2DModel.fromAssetPath(
        r'assets\models\Hiyori\Hiyori.model3.json',
      );

      expect(model.name, 'Hiyori');
      expect(model.assetDir, 'assets/models/Hiyori');
    });

    test('rejects paths that are not model3 JSON files', () {
      expect(
        () => Live2DModel.fromAssetPath('assets/models/Haru/Haru.json'),
        throwsArgumentError,
      );
    });
  });
}
