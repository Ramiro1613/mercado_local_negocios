# Revisión inicial de Negocios

Proyecto Firebase compartido: taxi-mercado-local.

La aplicación usa el perfil compartido clientes/{uid}, localizado por el teléfono
verificado. users/SUPER_ADMIN contiene la cuenta del panel, no los perfiles de
los usuarios. El campo roles de ese documento no concede acceso a Negocios.

La versión desplegada de Firestore coincide con mercado_local_client/firestore.rules.
La copia de taxi_ml y la del panel taxi-ml-trafico difieren. La versión activa de
Storage también difiere de las copias locales. Los archivos .txt de esta carpeta
son copias de revisión, no entradas de despliegue.

Firestore cubre el panel y sus productos, los anuncios, negocios, categorías,
menú y grupos de opciones, viajes, bloqueos, perfiles clientes, conductores y
orders. El catálogo activo admite lecturas de clientes autenticados por teléfono.
Los perfiles se leen por teléfono y se escriben con UID propietario.
La función isAdmin desplegada devuelve signedIn(), por lo que actualmente
concede los permisos de esa función a cualquier usuario autenticado.
Esta observación no se cambia en el parche aditivo.

Storage restringe logos, imágenes de menú y anuncios al panel y permite a
clientes ver imágenes del catálogo activo. El resto del bucket conserva una
regla temporal de acceso general hasta el 19 de noviembre de 2026.
Esta app no carga imágenes y no necesita modificar Storage.

La relación acordada para esta app es business/{id}.ownerUid. Solo el
administrador mediante un entorno de confianza asigna ese UID. Los campos
ownerName, email o phone no se usan como autorización. Una cuenta sin negocio
no entra a las tabs. Si coincide con varios negocios se bloquea la entrada y se
pide resolver la asignación, sin elegir uno automáticamente.

El flujo portado es teléfono internacional, SMS de seis dígitos, verificación
automática en plataformas compatibles, reenvío con token Android y tiempo de
recuperación automática de 60 segundos. En la referencia no hay cuenta
regresiva visual. El nombre existente se conserva. La aplicación pide solamente
notificaciones y permite continuar tras rechazarlas.

Taxi conserva notificationToken y la app cliente deliveryNotificationToken.
Negocios registra clientes/{uid}/devices/business_<instalacion> con app business.
Este esquema evita colisiones por app y dispositivo y no requiere modificar
los emisores de las otras apps. Un emisor futuro de Negocios deberá consultar
esos registros. La migración de las otras apps a devices queda fuera de esta
etapa.

Android: ksoft.mx.negocios_ml.
iOS: ksoft.mx.negociosMl.
Las apps ya están registradas. Android no tiene SHA-1/SHA-256 registradas.
Hay que agregar las huellas de depuración, distribución y Play App Signing en
Configuración del proyecto > General > tu app Android > Huellas de certificado.
En Authentication > Sign-in method verifica Teléfono y en Settings la región
de SMS México. Para iOS verifica la clave APNs en Cloud Messaging y las
capacidades Push Notifications y Background Modes (remote notifications y
background fetch) en Xcode, con la firma del equipo correspondiente.

No se despliegan reglas desde este proyecto. El parche propuesto debe revisarse
y aplicarse a la versión vigente desde la fuente de verdad compartida.

## Pendientes exactos para puesta en marcha

1. Firebase Console > taxi-mercado-local > Configuración del proyecto > General >
   Tus apps > Android ksoft.mx.negocios_ml > Agregar huella digital.
   Huellas del certificado debug local usado para este APK:
   SHA-1: 44:41:40:3D:92:C0:C5:E3:E5:D3:0B:4D:2B:73:1E:66:EB:A2:A3:56
   SHA-256: C6:E2:7D:00:DF:FD:A9:54:B7:31:47:BF:02:90:44:73:67:04:ED:2A:8C:BA:7B:CF:5E:4F:6B:52:D6:23:DC:8E
   Registrar también las huellas reales de firma de distribución y de Play App
   Signing cuando existan. No se inventaron certificados. Descargar de nuevo
   google-services.json después del registro y reemplazar android/app/google-services.json.
2. Authentication > Métodos de acceso > Teléfono: verificar que esté habilitado.
   Authentication > Configuración > Política de regiones SMS: permitir México.
   Para pruebas sin SMS real, configurar números de prueba en el proveedor Teléfono.
3. Authentication > Usuarios: copiar el UID de la cuenta del dueño.
   Firestore Database > business > documento elegido: agregar ownerUid (string)
   con ese UID exacto. Solo un negocio por cuenta en esta primera versión. Un dueño
   por negocio. No se infieren vínculos por nombre o teléfono.
4. Revisar business-access.patch: aplicar su contenido sobre las reglas vigentes
   compartidas desde la consola o fuente canónica, después de comparar otra vez
   la versión activa. No desplegar los .txt como configuración independiente.
   No requiere índice compuesto: ownerUid == UID con límite 2 usa índice simple.
   Si se excluyó manualmente ownerUid del índice automático, reactivarlo en
   Firestore > Índices > Campo único para colección business y campo ownerUid.
5. iOS: abrir ios/Runner.xcworkspace en macOS, seleccionar el equipo y firma de
   ksoft.mx.negociosMl. Confirmar Push Notifications y Background Modes > Remote
   notifications y Background fetch. Están preparados el plist real, recursos,
   esquema de retorno y entitlement APNs (development en Debug, production en
   Profile/Release). Firebase Console > Configuración > Cloud Messaging > app iOS:
   cargar una clave APNs válida de Apple con su Key ID y Team ID si aún falta.
   Validar en dispositivo; no se compiló iOS desde Windows.

El parche solo agrega lectura del negocio cuyo ownerUid coincide y escritura/
borrado de tokens propios en clientes/{uid}/devices/business_<uuid>. No agrega
escrituras de negocios, pedidos, productos ni lecturas de tokens desde clientes.
La cuenta del panel ya es quien puede escribir business bajo las reglas actuales.
La función isAdmin() excesivamente amplia afecta otros bloques (conductores),
no las escrituras de business: su corrección queda fuera de este parche aditivo.

Más adelante: para pedidos se requerirá businessId inmutable y coincidencia con
business/{businessId}.ownerUid para consultar y actualizar solo estados permitidos;
no permitir alterar customerId, totales ni pagos desde el cliente de negocio.
Para productos/menú se requerirá el mismo vínculo por businessId y validar campos
permitidos. Para datos del negocio, update de campos operativos específicos,
con ownerUid inmutable desde la app. No se implementaron esos permisos ahora.
Si se habilita carga de imágenes se necesitarán reglas de Storage específicas
por negocio y propietario; ahora no hay cambios de Storage.

Notificaciones: se conserva el token FCM tradicional (API aún soportada, marcada
como obsoleta en firebase_messaging 17) para compatibilidad con emisores FCM.
No se migró al protocolo FID/direct-send. El emisor futuro de Negocios debe leer
los documentos devices con app == business. La implementación actual solo
registra/renueva y elimina su instalación al salir; no implementa gestión de pedidos.
En Android 13 se recuerda si ya se solicitó el permiso, porque denied también
puede representar que aún no apareció el diálogo. El primer acceso sí lo solicita.

Validación: flutter analyze sin incidencias; pruebas de arranque con sesión,
nombre, permisos, cero/uno/varios negocios y respuestas antiguas tras salir;
pruebas locales de reglas en emulador y validación remota de sintaxis sin publicar.
La prueba real con SMS/FCM depende de completar los pasos de consola y APNs.
Guía oficial iOS: https://firebase.google.com/docs/auth/ios/phone-auth
