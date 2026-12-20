import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/src/method_channel_zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/zuraffa_permissions_android.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    try {
      await clearPlatformPermissionPort();
    } on StateError {
      // A case closed the registry: nothing left to release.
    }
  });

  test('registerWith installs the MethodChannel platform implementation', () {
    ZuraffaPermissionsAndroid.registerWith();

    expect(
      ZuraffaPermissionsPlatform.instance,
      isA<MethodChannelZuraffaPermissions>(),
    );
    expect(MethodChannelZuraffaPermissions.channel.name, 'zuraffa_permissions');
  });

  test('registerWith makes the default port the MethodChannel adapter', () {
    ZuraffaPermissionsAndroid.registerWith();

    expect(PermissionService().port, isA<MethodChannelPermissionAdapter>());
  });
}
