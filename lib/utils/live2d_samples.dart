import '../core/live2d_model.dart';

class Live2DSamples {
  // 플러그인 내부 assets 폴더의 파일 악세스 방법 예제: "packages/my_library/assets/images/my_image.png"
  // 따라서 Haru의 경우 "packages/flutter_live2d_ffi/assets/Haru/Haru.model3.json"가 된다.

  static const String _rootDir = 'packages/flutter_live2d_ffi/assets/models';

  /// Haru
  /// The Live2D basic model with twintails
  static const String _haruPath = '$_rootDir/Haru/Haru.model3.json';

  /// Hiyori Momose
  /// The school girl
  static const String _hiyoriPath = '$_rootDir/Hiyori/Hiyori.model3.json';

  /// Niziiro Mao
  /// The witch girl with a witch hat
  static const String _maoPath = '$_rootDir/Mao/Mao.model3.json';

  /// Mark-kun
  /// A little boy in American cartoon style
  static const String _markPath = '$_rootDir/Mark/Mark.model3.json';

  /// Jin Natori
  /// The butler guy with glasses
  static const String _natoriPath = '$_rootDir/Natori/Natori.model3.json';

  /// Rice Glassfield
  /// The magician girl with long white hair
  static const String _ricePath = '$_rootDir/Rice/Rice.model3.json';

  /// Wankoromochi
  /// The cute dog in a Japanese rice bowl
  static const String _wankoPath = '$_rootDir/Wanko/Wanko.model3.json';

  static List<Live2DModel> get all => [
        haru,
        hiyori,
        mao,
        mark,
        natori,
        rice,
        wanko,
      ];

  static Live2DModel haru = Live2DModel.fromAssetPath(_haruPath);
  static Live2DModel hiyori = Live2DModel.fromAssetPath(_hiyoriPath);
  static Live2DModel mao = Live2DModel.fromAssetPath(_maoPath);
  static Live2DModel mark = Live2DModel.fromAssetPath(_markPath);
  static Live2DModel natori = Live2DModel.fromAssetPath(_natoriPath);
  static Live2DModel rice = Live2DModel.fromAssetPath(_ricePath);
  static Live2DModel wanko = Live2DModel.fromAssetPath(_wankoPath);

  Live2DSamples._();
}
