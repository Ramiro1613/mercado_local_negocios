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
