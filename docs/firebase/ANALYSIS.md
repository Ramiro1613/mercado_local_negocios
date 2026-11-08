# Usuarios de Negocios

Los perfiles de esta app viven exclusivamente en usuarios/{telefonoE164}.
Ejemplo de ruta: usuarios/+525512345678. No usa ni migra clientes.
El panel crea: firstName, lastName, name, phone, businessId, createdAt, updatedAt.
El teléfono se normaliza a formato internacional con + y entre 8 y 15 dígitos.
No se infiere la lada. El ID único evita duplicar ese teléfono en varios negocios.

En Tráfico > Negocios > Detalle > Usuarios > Nuevo usuario se registra nombre,
apellidos y teléfono. businessId proviene del negocio abierto, no de un input.
La creación es transaccional: rechaza un teléfono existente sin sobrescribir
su nombre, negocio ni otros datos. El formulario no crea cuentas de Firebase Auth.

La persona abre negocios_ml y verifica el mismo teléfono con SMS. Firebase Auth
crea o reutiliza su cuenta de autenticación. La app lee usuarios/{teléfonoVerificado},
conserva el nombre registrado por el administrador y consulta el negocio señalado
por businessId. Sin registro o sin vínculo no entra. Cada usuario tiene un solo
businessId; varios usuarios pueden ser autorizados por el panel para un negocio.
ownerUid deja de intervenir en este flujo; no se modifica ni elimina de business.
No se usan roles ni perfiles de clientes para conceder acceso.

Tokens: usuarios/{teléfonoVerificado}/devices/business_<uuidInstalación>.
Solo se modifica el registro propio de Negocios. Los emisores futuros de esta
app deberán consultar esa subcolección; otras apps conservan sus tokens intactos.
Las preferencias locales de permiso siguen siendo por UID de Firebase Auth.

## Reglas preparadas, no publicadas

Se consultó la versión activa de Firestore antes de preparar el parche. Su ID
queda en active-versions.json (y active-version.json en el panel). La fuente
activa coincide con la copia anterior de mercado_local_client; la copia anterior
del panel estaba desactualizada y no incluía orders. rules.js del panel ahora
parte de la versión activa íntegra y solo agrega los bloques de esta función.
No se modificaron las reglas de clientes, viajes, conductores, anuncios o menú.

firestore.active.txt es la instantánea completa vigente.
firestore.proposed.txt contiene las adiciones exactas.
business-access.patch reemplaza el parche anterior basado en clientes/ownerUid;
no deben aplicarse ambos. El mismo parche está en el panel como
usuarios-access.patch, con destino rules.js. No hay firestore.rules en la raíz
de esta app ni configuración de despliegue de reglas aquí.

Los bloques nuevos permiten:
- Panel validado contra users/SUPER_ADMIN: listar, leer, crear y actualizar
  usuarios con businessId existente y campos/fechas validados.
- Persona con teléfono verificado: leer solo su perfil y cambiar únicamente
  name y updatedAt, conservando su vínculo. No puede autorregistrarse,
  eliminar usuarios ni cambiar phone, businessId o createdAt.
- Leer el negocio asignado incluso si está inactivo.
- Registrar, renovar y borrar solo sus tokens business por instalación.

No hay cambios de Storage ni índices compuestos requeridos. Las consultas del
panel usan el índice simple automático businessId de usuarios. Si existiera una
exclusión manual para ese campo, quitarla desde Firestore > Índices > Campo único.

Para habilitar producción hay que revisar y publicar el parche en el proyecto
compartido taxi-mercado-local. No se desplegó: la instrucción original requiere
confirmación explícita antes de publicar reglas. Hasta entonces el panel seguirá
recibiendo PERMISSION_DENIED para usuarios. No se crearon usuarios reales.

## Firebase móvil pendiente

Android ksoft.mx.negocios_ml e iOS ksoft.mx.negociosMl ya están registrados.
Firebase Console > Configuración > General > app Android > Agregar huella:
SHA-1 debug: 44:41:40:3D:92:C0:C5:E3:E5:D3:0B:4D:2B:73:1E:66:EB:A2:A3:56
SHA-256 debug: C6:E2:7D:00:DF:FD:A9:54:B7:31:47:BF:02:90:44:73:67:04:ED:2A:8C:BA:7B:CF:5E:4F:6B:52:D6:23:DC:8E
Añadir además las huellas reales de distribución y Play App Signing. Descargar
el google-services.json actualizado. Authentication > Métodos de acceso:
verificar Teléfono; Configuración > política SMS: permitir México.

En macOS abrir ios/Runner.xcworkspace, seleccionar equipo y firma del bundle,
confirmar Push Notifications y Background Modes (remote notifications, fetch),
y configurar clave APNs válida en Configuración > Cloud Messaging > app iOS.
Se prepararon el plist real, recurso Xcode, esquema de retorno y entitlement.
No se compiló iOS desde Windows. La prueba real de SMS/FCM requiere consola y
un dispositivo. Guía: https://firebase.google.com/docs/auth/ios/phone-auth

La función isAdmin() amplia de las reglas vigentes afecta otros bloques;
la autorización de usuarios nueva usa isPanelAccount(), no esa función.
Los permisos futuros de pedidos/productos deben verificar la relación de
usuarios.businessId con el businessId del recurso y restringir los campos de
actualización. No se implementan en este parche.
