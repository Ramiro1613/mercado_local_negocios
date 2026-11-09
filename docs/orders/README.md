# Análisis y contrato de pedidos

Fuente: orders, statusPayment (no paymentStatus), importes enteros MXN en centavos.
Los documentos actuales NO incluyen businessId raíz, nombre/teléfono del cliente
ni historial. lines incluye businessId/businessName/itemId/name/unitCents/quantity,
extras (IDs por grupo), extraLabels (texto con precios), instructions e imagePath.
El unitCents ya incluye extras: no sumarlos otra vez. deliveryCents hoy vale 5000.
createdAt es Timestamp enviado por la app; no es serverTimestamp actualmente.
Dirección: address (texto), deliveryAddress (coordenadas, calle, número, colonia,
ciudad y referencias). Forma de pago: cash o transfer; transfer usa pending_spei.
El único pedido revisado tiene esos campos, sin asumir nombre o teléfono.

Se agregarán desde servidor: businessId derivado de todas las líneas (deben ser
un mismo negocio), businessName, customerName/customerPhone obtenidos por Admin
SDK desde clientes/{customerId}, acceptanceExpiresAt y offerStartedAt cuando sea
accionable. No se modifican clientes ni las apps originales. Pedidos antiguos
requieren ejecutar el script de preparación para aparecer en la consulta nueva.

Referencia: taxi_ml observa viajes del cliente y abre avisos FCM; la recepción de
ofertas está en taxi_driver_ml con snapshots, oferta de 25 segundos, aceptación
por callable y FCM ride_offers. No se encontró bucle audible/vibración Dart para
copiar. Negocios usará canal nativo propio, cola de pedidos y repetición solo en
primer plano. En segundo plano/cerrada el aviso es FCM del sistema, no un bucle.
La entrega depende de permiso, red, APNs y restricciones del sistema operativo.

Negocios usa Provider/ChangeNotifier, Material3 deepPurple, IndexedStack, usuario
usuarios/{teléfonoVerificado}.businessId, tokens usuarios/{teléfono}/devices con
app business. El cliente usa clientes/{uid}.deliveryNotificationToken.
Cloud Functions ya existe: JavaScript, Node22, firebase-functions v2 y Admin13.
Se respetará ese runtime en módulos separados, sin crear un backend TypeScript
paralelo. No se despliegan funciones, reglas ni índices en esta tarea.

Historial: orders/{id}/statusHistory/{eventId}, inmutable, timestamp de servidor,
fromStatus/toStatus/actorUid/actorRole/reason. La transacción actualiza el pedido y
crea el evento al mismo tiempo; las reglas comprueban ambos documentos. El actor
business corresponde al teléfono verificado ligado a usuarios.businessId. El
servidor revalida las transiciones para sus operaciones/callable futuras.

Confirmados por el usuario: rejected, cancelled_by_business,
cancelled_by_customer, cancelled, delivery_failed; espera de 5 minutos.
Autorizado ajustar SOLO orders para impedir modificación de totales/productos por
el cliente: una regla aditiva no puede restringir un permiso previo permisivo.
Las demás colecciones conservan exactamente las reglas vigentes.

Catálogo: pending -> confirmed/rejected/cancelled_by_business (negocio),
confirmed -> preparing/cancelled_by_business; preparing -> ready_for_pickup o
cancelled_by_business. Cliente: pending -> cancelled_by_customer. Sistema:
pending -> cancelled por espera/pago. Repartidor futuro: ready_for_pickup ->
driver_assigned -> picked_up -> on_the_way -> delivered/delivery_failed.
No se habilitan aún escrituras de repartidor; requieren asignación segura.
Pago statusPayment pending_spei nunca suena ni se acepta. transfer requiere paid;
cash/pending sí se puede aceptar. statusPayment cancelled sale de activos.
La cancelación automática quedará desactivada por parámetro de configuración.
Los 5 minutos empiezan cuando el pedido se vuelve accionable, no antes del SPEI.

Las apps cliente/repartidor deben reutilizar los valores de order_status.dart y
los mensajes de delivery_status.js. No cambiar statusPayment por paymentStatus.

## Validación de esta implementación

Flutter analyze sin incidencias; 19 pruebas Flutter (incluye pantalla de 320x480,
cola, caché, selección desde aviso, transiciones, importes y mensajes). Backend:
14 pruebas, incluyendo regresiones de taxi. Emulador: 30 comprobaciones de reglas
y preparación server, incluyendo idempotencia y plazo SPEI antes/después de paid.
APK debug compilado. iOS y recepción real FCM pendientes de prueba en dispositivo
con funciones, índices y reglas publicadas por el usuario. No se ejecutó deploy.

Commits por etapas: modelo/análisis, listado, detalle, solicitudes, backend y
parche de reglas. El backend no tenía repositorio Git; se guardó primero una
línea base de su código existente y luego el commit de delivery, sin incluir
credenciales ni node_modules.

## Puesta en producción completada

Reglas de orders activas, cuatro funciones ACTIVE, tres índices READY y consultas
recent/incoming comprobadas contra producción. Se preparó el pedido histórico
entregado conservando sus campos operativos. La tarea programada está creada,
con DELIVERY_AUTO_CANCEL_ENABLED=false. Las otras funciones se verificaron sin
cambio de versión. Los registros deployment-status.json y *-deployment.json
contienen la verificación; DEPLOYMENT.md incluye el script aislado reproducible.
