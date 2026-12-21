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
    let adMob = FlutterMethodChannel(
      name: "smokefree/admob",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    adMob.setMethodCallHandler { call, result in
      if call.method == "getAppId" {
        result(Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
