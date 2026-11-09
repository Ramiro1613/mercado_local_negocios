# Pedidos de delivery: operación y despliegue

Las reglas de orders ya fueron publicadas con autorización del usuario y las
cuatro funciones de delivery están ACTIVE en us-central1. El callable rechazó
una llamada sin sesión. Se conservan intactas las otras funciones. Los tres índices de orders están READY y ambas consultas reales respondieron
correctamente; consultar los registros en negocios_ml/docs/orders.
El parche se rebasó sobre las reglas ff894bf4-9136-4217-a6b2-21aaec5ccdc0 y
se publicó como 268d799e-a964-42a4-8a6b-835b4c429535. Solo cambió orders.

## Funciones

Se mantienen JavaScript y Node22 porque el backend existente ya usa ese runtime.
No se añadió TypeScript ni otra infraestructura. Archivos:
delivery_status.js, delivery_orders.js, scripts/prepare-delivery-orders.js y
su prueba en test/delivery_status.test.js. index.js agrega sus exports al final.

Desde cloud_functions, con Firebase CLI autenticada y proyecto correcto:

```powershell
npm ci
npm test
.\scripts\deploy-delivery.ps1
```

Son cuatro funciones v2 en us-central1; la última usa Cloud Scheduler. Confirmar
Blaze y las APIs/IAM que solicite Firebase CLI. El filtro evita desplegar funciones
de taxi o de pagos que no cambiaron. Guía oficial:
https://firebase.google.com/docs/functions/manage-functions

DELIVERY_AUTO_CANCEL_ENABLED es un parámetro booleano con default false. Para
habilitarlo explícitamente, añadir DELIVERY_AUTO_CANCEL_ENABLED=true al archivo
.env.taxi-mercado-local del backend y volver a desplegar expireDeliveryOrders.
Los cinco minutos son RESPONSE_MINUTES en delivery_status.js y
businessResponseWindow en Flutter. El reloj comienza al volverse accionable,
no al crear un SPEI pendiente. Scheduler corre cada minuto (puede cancelar hasta
un minuto después del plazo). No cancela pedidos confirmados/preparando.
No se implementó expiración SPEI: falta una política del proveedor de pagos.

## Reglas e índices

Revisar orders-access.patch y comparar de nuevo con la versión activa ANTES de
aplicarlo en la fuente canónica compartida. El snapshot completo propuesto está
en firestore.proposed.txt. No desplegar la copia antigua de reglas del cliente.
El parche acepta la creación existente de cash/card con statusPayment pending y
transfer con pending_spei, sin permitir que el cliente cree paid, businessId raíz,
metadatos de servidor ni historial falso. Después de crear, solo admite cambios
de status permitidos con evento de historial atómico: nada de totales, productos,
pago, businessId o datos del cliente. El cliente puede cancelar solo en pending.
Tarjetas pendientes no se aceptan hasta paid; falta conectar el pago de delivery
con un backend de cobro real (el backend revisado tiene pagos de taxi, no delivery).
El rechazo o cancelación motivados sí son posibles mientras pending espera pago;
no se produce alerta ni se permite confirmar hasta que se haya pagado.
No habilita escrituras del futuro repartidor; usará un callable con validación
de asignación, además del catálogo de transiciones ya definido.

Crear los tres índices exactos de negocios_ml/docs/orders/firestore.indexes.json:
1. orders: businessId ASC, createdAt DESC.
2. orders: businessId ASC, status ASC, statusPayment ASC, createdAt ASC.
3. orders: status ASC, acceptanceExpiresAt ASC (solo Scheduler).
La definición es un complemento: combinar con los índices existentes; no borrar
otros índices ni desplegar un inventario incompleto. Se pueden crear en Console
Firestore > Índices > Índice compuesto. statusHistory usa índice simple de fecha.

## Pedidos anteriores

Los pedidos actuales no tienen businessId raíz. El trigger onCreate solo prepara
los nuevos; los existentes requieren backfill manual, sin tocar productos,
precios ni pagos. Con credenciales ADC de un administrador (nunca en las apps):

```powershell
$env:GOOGLE_CLOUD_PROJECT='taxi-mercado-local'
$env:LIMIT='100'
node scripts/prepare-delivery-orders.js
node scripts/prepare-delivery-orders.js --apply
```

La primera ejecución solo lista los IDs que faltan. La segunda prepara metadatos
y evento inicial; al hacerlo después de desplegar notifyDeliveryOrderChanges
el listado aparecerá, pero el backfill no envía automáticamente push de oferta.
Los pedidos mixtos o con negocio inexistente se registran como error y se omiten;
no se adivina ni asigna otro negocio. Se completaron los metadatos del único pedido histórico existente, ya entregado,
con precondición de versión. Se preservaron estado, pago, productos y totales;
el evento inicial indica explícitamente que es una importación histórica.

## Entrega de avisos y límites

Negocio: usuarios/{teléfono}/devices con app business, solo usuarios del businessId.
Cliente: clientes/{customerId}.deliveryNotificationToken, no notificationToken de taxi.
Se eliminan solo los tokens que FCM confirme inválidos, comprobando que el token
almacenado no cambió durante el envío. Ningún cliente tiene acceso a los registros
internos deliveryNotificationEvents (denegados por defecto en las reglas).

Cada evento/destinatario tiene una reclamación transaccional. Los reintentos de
Firestore no reenvían esa reclamación; prioridad alta, canal business_orders,
sonido default, orderId/businessId/status/statusPayment/eventId en data. Android
usa tag y APNs collapse-id estables. Esto es at-most-once: FCM no tiene una
transacción con Firestore, por lo que un fallo entre reclamar y enviar puede
perder un push. Los fallos quedan registrados en deliveryNotificationEvents y
la solicitud persiste en Firestore; no se promete exactamente una entrega.

En primer plano la app escucha Firestore y presenta su cola con alerta cada cuatro
segundos. Al pasar a segundo plano detiene esa repetición; con app cerrada FCM
muestra el aviso del sistema. Al tocarlo se abre el pedido de ese negocio. APNs,
permisos, modo silencio y restricciones del sistema siguen siendo necesarios.
iOS requiere validar en dispositivo físico; no se compila desde Windows.

## Prueba de integración manual

1. Publicar el parche revisado, crear índices y desplegar las cuatro funciones.
2. Crear usuario del negocio desde Tráfico; abrir negocios_ml y permitir avisos.
3. Desde la app cliente crear pedido real cash. Ver businessId, cliente y evento
   inicial completados por prepareDeliveryOrder. Debe aparecer y sonar.
4. Crear transfer/pending_spei: listado Esperando pago, sin alerta ni aceptación.
   El proveedor de pago/servidor de pruebas con Admin SDK debe cambiar a paid;
   la app cliente nunca debe hacerlo. Debe comenzar el plazo y llegar la solicitud.
5. Aceptar, preparar, listo: comprobar historial y avisos al token de app cliente.
6. Con dos dispositivos intentar aceptar/rechazar a la vez: solo una transacción
   gana. Con aplicación en segundo plano/cerrada, tocar el push y verificar detalle.

No se agregaron pedidos de prueba. La preparación del registro histórico solo
completó metadatos e historial sin alterar sus datos operativos.

## Paquete de despliegue aislado

El script deploy-delivery.ps1 genera .delivery-deploy con solo los módulos de
delivery, para evitar exigir secretos Stripe usados por otros módulos al
descubrir el backend completo. Conserva el codebase y filtra exactamente cuatro
funciones. --force confirma la política de reintentos de los triggers, sin incluir
otras funciones. El parámetro de cancelación automática queda false salvo que
se pase -EnableAutoCancel explícitamente. El paquete generado no se versiona.
