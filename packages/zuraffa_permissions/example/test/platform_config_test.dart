import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The example app is a workspace member; its tests run with the example
/// package root as the working directory (same convention as widget_test.dart).
String _readManifest(String relativePath) =>
    File(relativePath).readAsStringSync();

/// Asserts the given key is present and paired with the expected value
/// element: a string element or the self-closing true element.
void _expectKeyWithValue(String content, String key, String valueElement) {
  final tag = valueElement == 'true' ? '<true/>' : '<$valueElement>';
  final pattern = RegExp('<key>${RegExp.escape(key)}</key>\\s*$tag');
  expect(
    pattern.hasMatch(content),
    isTrue,
    reason: 'expected <key>$key</key> followed by $tag in the manifest',
  );
}

/// Minimal XML well-formedness check without an XML parser dependency: the
/// document must be a single wrapped dict element.
void _expectDictWrapped(String content, String label) {
  expect(content, contains('<dict>'), reason: '$label has no <dict>');
  expect(content, contains('</dict>'), reason: '$label has no </dict>');
}

void main() {
  late String iOSInfoPlist;
  late String macOSInfoPlist;

  setUpAll(() {
    iOSInfoPlist = _readManifest('ios/Runner/Info.plist');
    macOSInfoPlist = _readManifest('macos/Runner/Info.plist');
  });

  group('example platform manifests', () {
    group('iOS Runner/Info.plist usage descriptions', () {
      test('is a well-formed single <dict>', () {
        _expectDictWrapped(iOSInfoPlist, 'iOS Info.plist');
      });

      // Every built-in scope the Live tab can request needs a usage
      // description, or iOS terminates the app on request.
      for (final key in [
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
        'NSMicrophoneUsageDescription',
        'NSContactsUsageDescription',
        'NSCalendarsUsageDescription',
        'NSCalendarsFullAccessUsageDescription',
        'NSFaceIDUsageDescription',
        'NSLocationAlwaysAndWhenInUseUsageDescription',
        'NSUserTrackingUsageDescription',
      ]) {
        test('$key is declared', () {
          _expectKeyWithValue(iOSInfoPlist, key, 'string');
        });
      }

      test('pre-existing NSLocationWhenInUseUsageDescription is kept', () {
        _expectKeyWithValue(
          iOSInfoPlist,
          'NSLocationWhenInUseUsageDescription',
          'string',
        );
      });
    });

    group('macOS Runner/Info.plist usage descriptions', () {
      test('is a well-formed single <dict>', () {
        _expectDictWrapped(macOSInfoPlist, 'macOS Info.plist');
      });

      for (final key in [
        'NSCameraUsageDescription',
        'NSMicrophoneUsageDescription',
        'NSPhotoLibraryUsageDescription',
        'NSContactsUsageDescription',
        'NSCalendarsUsageDescription',
        'NSCalendarsFullAccessUsageDescription',
        'NSFaceIDUsageDescription',
      ]) {
        test('$key is declared', () {
          _expectKeyWithValue(macOSInfoPlist, key, 'string');
        });
      }
    });

    group('macOS entitlements', () {
      for (final filename in [
        'DebugProfile.entitlements',
        'Release.entitlements',
      ]) {
        group(filename, () {
          String content() => _readManifest('macos/Runner/$filename');

          test('is a well-formed single <dict>', () {
            _expectDictWrapped(content(), filename);
          });

          for (final entitlement in [
            'com.apple.security.device.audio-input',
            'com.apple.security.personal-information.photos-library',
            'com.apple.security.personal-information.contacts',
            'com.apple.security.personal-information.calendars',
          ]) {
            test('$entitlement is enabled', () {
              _expectKeyWithValue(content(), entitlement, 'true');
            });
          }
        });
      }
    });
  });
}
