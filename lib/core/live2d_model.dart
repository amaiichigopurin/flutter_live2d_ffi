class Live2DModel {
  final int index;
  final String name;
  final String fileName;
  final String assetDir;
  final String? nativePath;

  const Live2DModel({
    this.index = -1,
    required this.name,
    required this.fileName,
    required this.assetDir,
    this.nativePath,
  });

  factory Live2DModel.fromAssetPath(String modelAssetPath, {int? index}) {
    final normalizedPath = modelAssetPath.replaceAll('\\', '/');
    final pathParts =
        normalizedPath.split('/').where((part) => part.isNotEmpty).toList();
    if (pathParts.length < 2 || !pathParts.last.endsWith('.model3.json')) {
      throw ArgumentError.value(
        modelAssetPath,
        'modelAssetPath',
        'Expected a path ending in .model3.json',
      );
    }
    final fileName = pathParts.last;
    final modelName =
        fileName.substring(0, fileName.length - '.model3.json'.length);
    final assetDir = pathParts.sublist(0, pathParts.length - 1).join('/');

    return Live2DModel(
      index: index ?? -1,
      name: modelName,
      fileName: fileName,
      assetDir: assetDir,
    );
  }

  Live2DModel copyWith({
    int? index,
    String? nativePath,
  }) {
    return Live2DModel(
      index: index ?? this.index,
      name: name,
      fileName: fileName,
      assetDir: assetDir,
      nativePath: nativePath ?? this.nativePath,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Live2DModel &&
        other.index == index &&
        other.name == name &&
        other.fileName == fileName &&
        other.assetDir == assetDir &&
        other.nativePath == nativePath;
  }

  @override
  int get hashCode {
    return index.hashCode ^
        name.hashCode ^
        fileName.hashCode ^
        assetDir.hashCode ^
        nativePath.hashCode;
  }
}
