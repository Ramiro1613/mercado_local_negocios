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

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if notification.request.identifier.hasPrefix("business-order-"),
       !(notification.request.trigger is UNPushNotificationTrigger) {
      completionHandler([.banner, .list, .sound])
      return
    }
    super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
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
      case "initialize": result(nil)
      case "alert", "stop":
        guard let args = call.arguments as? [String: String], let orderId = args["orderId"] else {
          result(FlutterError(code: "order", message: "Pedido no disponible", details: nil))
          return
        }
        let center = UNUserNotificationCenter.current()
        let id = "business-order-" + orderId
        if call.method == "stop" {
          center.removePendingNotificationRequests(withIdentifiers: [id])
          center.removeDeliveredNotifications(withIdentifiers: [id])
          result(nil)
          return
        }
        let content = UNMutableNotificationContent()
        content.title = "Nuevo pedido " + (args["number"] ?? "")
        content.body = "Abre Negocios para revisar la solicitud."
        content.sound = UNNotificationSound(named: UNNotificationSoundName("ride_offer_alert.wav"))
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil)) { error in
          DispatchQueue.main.async {
            if let error { result(FlutterError(code: "order", message: error.localizedDescription, details: nil)) }
            else { result(nil) }
          }
        }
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
