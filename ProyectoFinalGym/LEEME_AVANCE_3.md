# GymSwift – Avance 3

**Login:** `admin` / `admin123` (sin Face ID: se quitó el botón).

## Qué se conectó
- **Socios → celda** abre el **Detalle** (`showSocioDetalle`): estado de la suscripción, carnet con **QR (contiene el DNI)**, "Editar" (`showSocioForm`) y "Renovar suscripción" (`showRenovar`, abre el formulario de suscripción con el socio y el plan ya elegidos).
- **Socios → Check-in** (`showCheckIn`): verifica por DNI. Verde = permitido, amarillo = por vencer (pasa y se registra), rojo = denegado (DNI inválido, no existe, inactivo, sin suscripción o vencida). Una asistencia por socio y por día.
- **Pagos → Resumen → Asistencias** (`showAsistencias`): lista de asistencias. El Dashboard ahora muestra "Asistencias de hoy".
- **Suscripciones → Avisos** (`showAvisos`): notificaciones locales a las 9:00 am, 1, 3 o 7 días antes del vencimiento. Se reprograman solas cada vez que se guarda algo.
- **Pagos → Cerrar sesión** (botón izquierdo) vuelve al Login.

## Importante
- Se agregó la entidad **Asistencia** con una *nueva versión del modelo* (`ProyectoFinalGym 2.xcdatamodel`). Los datos que ya tengan se migran solos.
- Las notificaciones piden permiso al abrir la app por primera vez. En el simulador funcionan igual; para probarlas rápido, pongan una suscripción que venza en 1 día y cambien la hora del simulador, o mira la lista de la pantalla Avisos.
