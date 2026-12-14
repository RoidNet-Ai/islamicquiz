// The name under the icon, on both platforms and in both languages.
//
// The app ships Arabic and English, and it called itself «Islamic Quiz» on both
// platforms with no Arabic override - so an Arabic phone showed an English name
// under the icon while the app itself opened in Arabic. The store title was
// already right and is not this test's business: this is the launcher name only.
//
// The test reads the four places the name actually lives rather than a constant
// here, so editing one platform without the other fails:
//   android/app/src/main/AndroidManifest.xml   (the label, as a resource)
//   android/app/src/main/res/values/strings.xml
//   android/app/src/main/res/values-ar/strings.xml
//   ios/Runner/Info.plist                      (CFBundleDisplayName)
//   ios/Runner/ar.lproj/InfoPlist.strings      (CFBundleDisplayName)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';

String _read(String path) {
  final f = File(path);
  expect(f.existsSync(), isTrue, reason: '$path is missing');
  return f.readAsStringSync();
}

/// The value of `name` in an Android strings.xml, or null.
String? _androidName(String xml, String name) {
  final m = RegExp(
          '<string\\s+name="$name"\\s*>(.*?)</string>', dotAll: true)
      .firstMatch(xml);
  return m?.group(1)?.trim();
}

/// The value of `key` in an Info.plist, or null.
String? _plistString(String plist, String key) {
  final m = RegExp(
          '<key>$key</key>\\s*<string>(.*?)</string>', dotAll: true)
      .firstMatch(plist);
  return m?.group(1)?.trim();
}

/// The value of `key` in an InfoPlist.strings, or null.
String? _stringsValue(String file, String key) {
  final m = RegExp('"$key"\\s*=\\s*"(.*?)";', dotAll: true).firstMatch(file);
  return m?.group(1)?.trim();
}

void main() {
  test('the launcher name agrees across platforms and has an Arabic override',
      () {
    final manifest = _read('android/app/src/main/AndroidManifest.xml');
    final androidEn =
        _androidName(_read('android/app/src/main/res/values/strings.xml'),
            'app_name');
    final androidAr =
        _androidName(_read('android/app/src/main/res/values-ar/strings.xml'),
            'app_name');
    final iosPl = _read('ios/Runner/Info.plist');
    final iosEn = _plistString(iosPl, 'CFBundleDisplayName');
    final iosArFile = _read('ios/Runner/ar.lproj/InfoPlist.strings');
    final iosAr = _stringsValue(iosArFile, 'CFBundleDisplayName');

    // The label has to be the resource, or the Arabic override never applies.
    expect(manifest.contains('android:label="@string/app_name"'), isTrue,
        reason: 'the Android label must be @string/app_name, not a literal');

    expect(androidEn, isNotNull, reason: 'no app_name in values/strings.xml');
    expect(iosEn, isNotNull, reason: 'no CFBundleDisplayName in Info.plist');
    expect(androidEn, iosEn,
        reason: 'Android and iOS disagree on the English name: '
            '«$androidEn» vs «$iosEn»');

    expect(androidAr, isNotNull,
        reason: 'no Arabic app_name in res/values-ar/strings.xml');
    expect(iosAr, isNotNull,
        reason: 'no Arabic CFBundleDisplayName in ios/Runner/ar.lproj');
    expect(androidAr, iosAr,
        reason: 'Android and iOS disagree on the Arabic name: '
            '«$androidAr» vs «$iosAr»');

    expect(androidAr, isNot(androidEn),
        reason: 'the Arabic override repeats the English name, so an Arabic '
            'phone would still show «$androidEn»');

    // The name under the icon is the name the app calls itself.
    expect(androidEn, S('en').t('app_name'),
        reason: 'the English launcher name is not the English app_name string');
    expect(androidAr, S('ar').t('app_name'),
        reason: 'the Arabic launcher name is not the Arabic app_name string');
  });
}
