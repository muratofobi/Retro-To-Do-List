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
      let allowed = (1...12).map { "Logo\($0)" }
      let state = { () -> [String: Any] in
        ["supported": app.supportsAlternateIcons, "name": app.alternateIconName ?? "Logo1"]
      }
      let alternate: String?
      switch call.method {
      case "getState":
        guard app.supportsAlternateIcons, let current = app.alternateIconName,
              !allowed.contains(current) else {
          result(state())
          return
        }
        // Recover retired system selections without retaining retired assets.
        alternate = nil
      case "setIcon":
        guard let name = call.arguments as? String, allowed.contains(name) else {
          result(FlutterError(code: "invalid_icon", message: "Unknown icon", details: nil))
          return
        }
        guard app.supportsAlternateIcons else {
          result(FlutterError(code: "unsupported", message: "Alternate icons unavailable", details: nil))
          return
        }
        alternate = name == "Logo1" ? nil : name
      default:
        result(FlutterMethodNotImplemented)
        return
      }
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
    }
  }
}
