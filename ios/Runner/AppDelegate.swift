import AudioToolbox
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
    let orders = FlutterMethodChannel(name: "negocios/orders", binaryMessenger: registrar.messenger())
    orders.setMethodCallHandler { call, result in
      switch call.method {
      case "initialize", "stop": result(nil)
      case "alert": AudioServicesPlayAlertSound(1005); AudioServicesPlaySystemSound(kSystemSoundID_Vibrate); result(nil)
      case "call":
        guard let args = call.arguments as? [String: String], let phone = args["phone"], phone.range(of: "^[+]?[0-9]{7,15}$", options: .regularExpression) != nil, let url = URL(string: "tel:" + phone) else { result(FlutterError(code: "phone", message: "Teléfono no disponible", details: nil)); return }
        UIApplication.shared.open(url) { opened in
          if opened { result(nil) } else { result(FlutterError(code: "phone", message: "No se pudo abrir la llamada", details: nil)) }
        }
      default: result(FlutterMethodNotImplemented)
      }
    }
  }
}
