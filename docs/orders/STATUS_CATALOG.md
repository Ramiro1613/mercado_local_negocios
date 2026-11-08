# Catálogo compartido de pedidos

Campo canónico: status. Campo de pago existente: statusPayment (no paymentStatus).
Este contrato se documenta para mercado_local_client y la app futura de repartidor;
no se modificaron sus pantallas. En cada runtime los valores están centralizados:
Flutter: lib/orders/models/order_status.dart; servidor: delivery_status.js.

| Valor | Etiqueta | Aviso al cliente |
| --- | --- | --- |
| pending | Esperando aceptación | Pedido recibido, pendiente de respuesta |
| confirmed | Aceptado | Tu pedido fue aceptado por [negocio] |
| preparing | En preparación | Estamos preparando tu pedido |
| ready_for_pickup | Listo para recoger | Tu pedido está listo y esperando al repartidor |
| driver_assigned | Repartidor asignado | Un repartidor aceptó tu pedido |
| picked_up | Recogido | El repartidor ya tiene tu pedido |
| on_the_way | En camino | Tu pedido va en camino |
| delivered | Entregado | ¡Tu pedido fue entregado! Que lo disfrutes |
| rejected | Rechazado | El negocio rechazó tu pedido, con motivo |
| cancelled_by_business | Cancelado por el negocio | El negocio canceló tu pedido, con motivo |
| cancelled_by_customer | Cancelado por el cliente | Cancelaste tu pedido, con motivo |
| cancelled | Cancelado por el sistema | Tu pedido fue cancelado, con motivo |
| delivery_failed | Entrega fallida | No se pudo entregar tu pedido. Contacta a soporte |

Negocio: pending -> confirmed / rejected / cancelled_by_business;
confirmed -> preparing / cancelled_by_business;
preparing -> ready_for_pickup / cancelled_by_business.
Aceptar y avanzar requieren pago accionable; rechazar/cancelar requiere motivo.
No hay acciones de negocio cuando statusPayment es cancelled.
Cliente: solo pending -> cancelled_by_customer, con historial.
Sistema: pending -> cancelled por espera; falta de pago requiere la política del
proveedor, todavía pendiente.
Repartidor (catálogo, no permisos de escritura todavía): ready_for_pickup ->
driver_assigned -> picked_up -> on_the_way -> delivered / delivery_failed.
Los estados excepcionales y delivered son terminales, sin regreso a pending.

Pago: pending_spei = Esperando pago SPEI; paid = Pagado; cancelled = Pago
cancelado; pending = Pago pendiente. En transfer y card se requiere paid para
confirmar o sonar. Cash/pending es accionable porque se cobra al entregar.
Cambiar a paid notifica «Recibimos tu pago». Cancelar el pago notifica que el
pedido ya no está activo. Nunca usar el token de taxi para avisos de delivery.

Cada transición requiere orders/{id}/statusHistory/{eventId} con fromStatus,
toStatus, actorUid, actorRole (business/customer/driver/system), createdAt de
servidor y reason. updatedAt/statusUpdatedAt del pedido son timestamps de servidor.
La transacción crea evento y actualiza status/lastStatusEventId al mismo tiempo.
Nunca enviar cambios de precio, productos, cliente o pago junto con un cambio
de estado. El backend de pago es el único responsable de statusPayment.

La aplicación cliente aún muestra su interfaz anterior: debe adoptar las etiquetas
y escuchar statusHistory en una tarea posterior. Cancelación de un pedido pagado
no ejecuta un reembolso; requiere integrar la política de pagos antes de ofrecer
reembolsos automáticos. No se simularon cobros ni devoluciones.
