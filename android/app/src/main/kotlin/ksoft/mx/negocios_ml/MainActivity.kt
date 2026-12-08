package ksoft.mx.negocios_ml

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
 private val orderChannel = "business_order_offers_v2"
 private val sound get() = Uri.parse("android.resource://$packageName/${R.raw.ride_offer_alert}")
 private val notifications get() = getSystemService(NotificationManager::class.java)
 private fun channel() {
  if(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
   val notification=NotificationChannel(orderChannel, "Solicitudes de pedidos",NotificationManager.IMPORTANCE_HIGH)
   notification.description="Avisos de pedidos nuevos que requieren respuesta"
   notification.enableVibration(true)
   notification.setSound(sound,AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
   notifications.createNotificationChannel(notification)
  }
 }

 @Suppress("DEPRECATION")
 private fun showOrder(orderId: String, number: String) {
  val open = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
  val pending = PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE)
  val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
   Notification.Builder(this, orderChannel)
  } else {
   Notification.Builder(this).setSound(sound).setDefaults(Notification.DEFAULT_VIBRATE)
    .setPriority(Notification.PRIORITY_HIGH)
  }
  notifications.notify("order:$orderId", 1, builder
   .setSmallIcon(R.drawable.ic_stat_order)
   .setContentTitle("Nuevo pedido $number")
   .setContentText("Abre Negocios para revisar la solicitud.")
   .setContentIntent(pending)
   .setAutoCancel(true)
   .setOnlyAlertOnce(true)
   .setVisibility(Notification.VISIBILITY_PRIVATE)
   .build())
 }
 override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
  super.configureFlutterEngine(flutterEngine)
  channel()
  MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"negocios/settings").setMethodCallHandler { call, result ->
   if(call.method=="openNotificationSettings") {
    try {startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,packageName));result.success(null)}
    catch(e:Exception){result.error("settings","No se pudieron abrir los ajustes",null)}
   }else result.notImplemented()
  }
  MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"negocios/orders").setMethodCallHandler { call,result ->
   try {
    when(call.method) {
     "initialize" -> {channel();result.success(null)}
     "alert" -> {
      showOrder(requireNotNull(call.argument<String>("orderId")), requireNotNull(call.argument<String>("number")))
      result.success(null)
     }
     "stop" -> {notifications.cancel("order:${requireNotNull(call.argument<String>("orderId"))}", 1);result.success(null)}
     "call" -> {val phone=call.argument<String>("phone")?:"";if(!phone.matches(Regex("^[+]?[0-9]{7,15}$")))throw IllegalArgumentException();startActivity(Intent(Intent.ACTION_DIAL,Uri.parse("tel:"+phone)));result.success(null)}
     else -> result.notImplemented()
    }
   }catch(e:Exception){result.error("orders","No se pudo completar la acción",null)}
  }
 }
}
