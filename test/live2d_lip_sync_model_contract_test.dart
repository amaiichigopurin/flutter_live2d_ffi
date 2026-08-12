import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the production Hiyori model exposes a lip-sync parameter', () {
    final model = jsonDecode(
      File('assets/models/Hiyori/Hiyori.model3.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final groups = model['Groups'] as List<dynamic>;
    final lipSync = groups.cast<Map<String, dynamic>>().singleWhere(
          (group) =>
              group['Target'] == 'Parameter' && group['Name'] == 'LipSync',
        );

    expect(lipSync['Ids'], contains('ParamMouthOpenY'));

    final displayInfo = jsonDecode(
      File('assets/models/Hiyori/Hiyori.cdi3.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final parameterIds = (displayInfo['Parameters'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((parameter) => parameter['Id']);
    expect(parameterIds, contains('ParamMouthForm'));
  });

  test('Android and iOS renderers apply the pronunciation form parameter', () {
    for (final path in [
      'android/src/main/cpp/LAppModel.cpp',
      'ios/Live2D/LAppModel.mm',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, contains('GetId(ParamMouthForm)'));
      expect(
        source,
        contains('SetParameterValue(_idParamMouthForm'),
        reason: '$path must apply the viseme form in the render loop.',
      );
    }
  });
}
