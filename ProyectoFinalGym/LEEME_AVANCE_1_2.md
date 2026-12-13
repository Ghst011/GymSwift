# GymSwift – Avance 1 y 2

Abrir `ProyectoFinalGym/ProyectoFinalGym.xcodeproj`, elegir un simulador iPhone y Run.

**Login por defecto:** usuario `admin` / contraseña `admin123`
(se crea la primera vez que abre la app; en Core Data se guarda solo el hash SHA-256 con sal).
Al primer arranque también se crean 3 planes de ejemplo (Mensual, Trimestral, Anual).

## Flujo
Login → Tab bar (Socios · Suscripciones · Pagos)
- Socios: buscar, crear/editar (toque en celda), eliminar (deslizar).
- Suscripciones (raíz) → botón "Planes" → lista de planes y formulario de plan.
- Nueva suscripción → "Guardar y registrar pago" → Registro de pago (segue `showPagoForm`).
- Pagos: historial + "Resumen" (dashboard).

## Pendiente para el Avance 3 (dejado dibujado / con aviso)
Botón Check-in, botón Face ID, detalle de socio con QR, pantalla de check-in.

## Código
- `Models/` entidades Core Data (Socio, Plan, Suscripcion, Pago, Administrador)
- `Core/` DataStore (contexto, fetch, save, datos iniciales), AuthService, Extensions
- `Controllers/` un archivo por pantalla; cada `@IBOutlet`/`@IBAction` está conectado en el storyboard.
