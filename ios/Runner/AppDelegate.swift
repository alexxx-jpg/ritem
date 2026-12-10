import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications: lets the plugin handle taps on reminders and
    // present them while the app is in the foreground.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let backup = FlutterMethodChannel(
      name: "ritem/backup",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    backup.setMethodCallHandler { call, result in
      guard call.method == "exclude" || call.method == "isExcluded" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = call.arguments as? String else {
        result(FlutterError(code: "bad_args", message: "Expected a file path", details: nil))
        return
      }
      if call.method == "isExcluded" {
        do {
          let values = try URL(fileURLWithPath: path).resourceValues(forKeys: [.isExcludedFromBackupKey])
          result(values.isExcludedFromBackup ?? false)
        } catch {
          result(FlutterError(code: "is_excluded_failed", message: error.localizedDescription, details: nil))
        }
        return
      }
      do {
        try AppDelegate.excludeFromBackup(path: path)
        result(nil)
      } catch {
        result(FlutterError(code: "exclude_failed", message: error.localizedDescription, details: nil))
      }
    }
  }

  /// Sets isExcludedFromBackup on the database file and its -wal/-shm siblings (if present).
  private static func excludeFromBackup(path: String) throws {
    let fm = FileManager.default
    for candidate in [path, path + "-wal", path + "-shm"] where fm.fileExists(atPath: candidate) {
      var url = URL(fileURLWithPath: candidate)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try url.setResourceValues(values)
    }
  }
}
