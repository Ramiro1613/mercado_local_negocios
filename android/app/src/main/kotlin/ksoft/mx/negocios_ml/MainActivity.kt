package ksoft.mx.negocios_ml

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
 private var tone: Ringtone? = null
 private fun channel() {
  if(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
   val manager=getSystemService(NOTIFICATION_SERVICE) as NotificationManager
   val notification=NotificationChannel("business_orders", "Solicitudes de pedidos",NotificationManager.IMPORTANCE_HIGH)
   notification.description="Avisos de pedidos nuevos que requieren respuesta"
   notification.enableVibration(true)
   notification.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
   manager.createNotificationChannel(notification)
  }
 }
 private fun stopAlert(){tone?.stop();(getSystemService(VIBRATOR_SERVICE) as Vibrator).cancel()}
 override fun onPause(){stopAlert();super.onPause()}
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
      tone?.stop()
      tone=RingtoneManager.getRingtone(this,RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION))
      tone?.play()
      val vibrator=getSystemService(VIBRATOR_SERVICE) as Vibrator
      if(Build.VERSION.SDK_INT >= 26)vibrator.vibrate(VibrationEffect.createOneShot(500,VibrationEffect.DEFAULT_AMPLITUDE))else vibrator.vibrate(500)
      result.success(null)
     }
     "stop" -> {stopAlert();result.success(null)}
     "call" -> {val phone=call.argument<String>("phone")?:"";if(!phone.matches(Regex("^[+]?[0-9]{7,15}$")))throw IllegalArgumentException();startActivity(Intent(Intent.ACTION_DIAL,Uri.parse("tel:"+phone)));result.success(null)}
     else -> result.notImplemented()
    }
   }catch(e:Exception){result.error("orders","No se pudo completar la acción",null)}
  }
 }
}
