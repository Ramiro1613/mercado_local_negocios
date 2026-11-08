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
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NegociosSettings")!
    let channel = FlutterMethodChannel(name: "negocios/settings", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "openNotificationSettings" else { result(FlutterMethodNotImplemented); return }
      guard let url = URL(string: UIApplication.openSettingsURLString) else { result(FlutterError(code: "settings", message: "No se pudieron abrir los ajustes", details: nil)); return }
      UIApplication.shared.open(url) { opened in
        if opened { result(nil) } else { result(FlutterError(code: "settings", message: "No se pudieron abrir los ajustes", details: nil)) }
      }
    }
  }
}
