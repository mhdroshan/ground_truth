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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VpnDetector") {
      let channel = FlutterMethodChannel(
        name: "com.groundtruth.groundtruth/vpn",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        if call.method == "isVpnActive" {
          result(Self.isVpnActive())
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  private static func isVpnActive() -> Bool {
    guard let cfDict = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
          let scoped = cfDict["__SCOPED__"] as? [String: Any] else {
      return false
    }
    let vpnPrefixes = ["tap", "tun", "ppp", "ipsec", "utun", "wg"]
    for key in scoped.keys {
      let lower = key.lowercased()
      if vpnPrefixes.contains(where: { lower.contains($0) }) {
        return true
      }
    }
    return false
  }
}
