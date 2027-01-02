# zuraffa_permissions_ios

The endorsed iOS implementation of [`zuraffa_permissions`](https://pub.dev/packages/zuraffa_permissions),
backed by AVFoundation, Photos, CoreLocation, and
UNUserNotificationCenter.

## Usage

This package is [endorsed](https://docs.flutter.dev/packages-and-plugins/developing-packages#endorsed-federated-plugin)
and automatically included when you depend on `zuraffa_permissions` on
iOS. You should not need to depend on it directly.

Note: scope prompts require the matching usage descriptions in your
app's `Info.plist` (e.g. `NSCameraUsageDescription`,
`NSLocationWhenInUseUsageDescription`). The `tracking` scope uses
`AppTrackingTransparency` and requires `NSUserTrackingUsageDescription`
in the host app's `Info.plist` (the system only prompts when the app
is active).

See the main [zuraffa_permissions](https://pub.dev/packages/zuraffa_permissions)
package for full documentation.
