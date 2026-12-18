import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "retro_todo/privacy",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "openPolicy" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let link = call.arguments as? String, let url = URL(string: link),
            url.scheme == "https", url.host == "sites.google.com" else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { opened in
        result(opened)
      }
    }
    let icons = FlutterMethodChannel(
      name: "retro_todo/app_icons",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    icons.setMethodCallHandler { call, result in
      let app = UIApplication.shared
      let state = { () -> [String: Any] in
        ["supported": app.supportsAlternateIcons, "name": app.alternateIconName ?? "Logo1"]
      }
      if call.method == "getState" {
        result(state())
      } else if call.method == "setIcon" {
        let allowed = ["Logo1", "Logo2", "Logo3", "Logo4", "Logo5", "Logo6", "Logo7", "Logo8", "Logo9", "Classic"]
        guard let name = call.arguments as? String, allowed.contains(name) else {
          result(FlutterError(code: "invalid_icon", message: "Unknown icon", details: nil))
          return
        }
        guard app.supportsAlternateIcons else {
          result(FlutterError(code: "unsupported", message: "Alternate icons unavailable", details: nil))
          return
        }
        let alternate = name == "Logo1" ? nil : name
        if app.alternateIconName == alternate {
          result(state())
          return
        }
        app.setAlternateIconName(alternate) { error in
          DispatchQueue.main.async {
            if let error = error {
              result(FlutterError(code: "icon_change_failed", message: error.localizedDescription, details: nil))
            } else {
              result(state())
            }
          }
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
