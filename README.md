# Mercado Local Negocios

Aplicación Flutter para recibir y administrar pedidos de Mercado Local. Android usa `ksoft.mx.negocios_ml` e iOS usa `ksoft.mx.negociosMl`. La configuración de cliente de Firebase para `taxi-mercado-local` está incluida.

## Preparar una computadora nueva

Usa Flutter 3.47.7 con Dart 3.13.5 como referencia. Para Android necesitas el SDK de Android y un JDK compatible con Android Studio. Para iOS necesitas macOS con Xcode y sus herramientas de línea de comandos. En Windows, activa el **Modo de desarrollador** si Flutter indica que necesita enlaces simbólicos para los plugins.

```sh
git clone https://github.com/Ramiro1613/mercado_local_negocios.git
cd mercado_local_negocios
flutter doctor -v
flutter pub get
flutter test
```

## Android

```sh
flutter build apk --debug
```

Usa `flutter run` para instalar y ejecutar en un dispositivo conectado o emulador. Las claves de firma para distribución se configuran de forma local.

## iOS en Mac

El proyecto requiere iOS 15 o superior y usa Swift Package Manager. Ejecuta la compilación para el simulador antes de abrir el workspace para que Flutter genere sus dependencias.

```sh
flutter build ios --simulator
open ios/Runner.xcworkspace
```

Para un iPhone físico, configura el equipo de Apple Developer en **Signing & Capabilities**. Comprueba el inicio por SMS y las notificaciones de pedidos en un dispositivo real con firma y aprovisionamiento válidos.
