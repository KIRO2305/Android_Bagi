import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(name: "campus/device", binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler { call, result in
        let defaults = UserDefaults.standard
        let storageKey = "campus_state"
        if call.method == "readAll" {
          result(defaults.dictionary(forKey: storageKey) ?? [:])
        } else if call.method == "write",
                  let args = call.arguments as? [String: Any],
                  let key = args["key"], let name = key as? String,
                  let value = args["value"] {
          var state = defaults.dictionary(forKey: storageKey) ?? [:]
          state[name] = value
          defaults.set(state, forKey: storageKey)
          result(true)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
