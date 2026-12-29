import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    Shortcuts.listen(on: engineBridge.applicationRegistrar.messenger())
  }
}

/// T-79: Mushaf, Tasmee, Adhkar and Qibla behind a long press on the icon.
/// Dart sends the labels in the app's language and opens the chosen route.
enum Shortcuts {
  private static var channel: FlutterMethodChannel?
  private static var pending: String?
  private static let icons = [
    ("mushaf", "book"), ("tasmee", "mic"), ("adhkar", "circle.grid.cross"),
    ("tab:3", "location.north.circle"),
  ]

  static func listen(on messenger: FlutterBinaryMessenger) {
    let ch = FlutterMethodChannel(name: "awbah/adhan", binaryMessenger: messenger)
    ch.setMethodCallHandler { call, result in
      switch call.method {
      case "shortcuts":
        let labels = call.arguments as? [String: String] ?? [:]
        UIApplication.shared.shortcutItems = icons.compactMap { route, icon in
          labels[route].map {
            UIApplicationShortcutItem(
              type: route, localizedTitle: $0, localizedSubtitle: nil,
              icon: UIApplicationShortcutIcon(systemImageName: icon))
          }
        }
        result(true)
      case "launchRoute":
        result(pending)
        pending = nil
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  /// The app was opened by a shortcut: Dart asks for the route when it is up.
  static func launched(_ item: UIApplicationShortcutItem) { pending = item.type }

  /// The app was already running.
  static func open(_ item: UIApplicationShortcutItem) {
    channel?.invokeMethod("route", arguments: item.type)
  }
}
