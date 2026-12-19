# GymSwift – Avance 4: capa REST con Firebase (Firestore)

La app consume la **API REST de Firestore** con `URLSession` (sin SDK de Firebase).
Core Data sigue siendo la base local; Firestore es la copia en la nube.

## Configuración (una sola vez)
1. Crear el proyecto en https://console.firebase.google.com y la base **Firestore Database** (modo de prueba).
2. Registrar una **app iOS** con el Bundle ID `cibertec.com.ProyectoFinalGym` y descargar `GoogleService-Info.plist`.
3. Copiar `GoogleService-Info.plist` a `ProyectoFinalGym/ProyectoFinalGym/` (junto a `Info.plist`) o arrastrarlo a Xcode marcando el target.
   Solo se usan `PROJECT_ID` y `API_KEY`. Sin el archivo la app funciona igual, solo con Core Data.

## Código
- `Core/FirebaseConfig.swift`: lee PROJECT_ID y API_KEY del plist.
- `Core/FirestoreClient.swift`: peticiones REST (GET listar, PATCH crear/editar, DELETE eliminar).
- `Core/SyncService.swift`: envía a Firestore cada cambio guardado en Core Data y permite subir/descargar todo.
- `Controllers/DashboardVC.swift`: botón de nube (arriba a la derecha) para sincronizar manualmente.

## Colecciones en Firestore
`planes`, `socios`, `suscripciones`, `pagos`, `asistencias` (el administrador no se sube).
Cada documento usa como ID el `id` (UUID) del registro en Core Data.

## Cómo probar
- Crear un socio, un plan o una suscripción: aparece solo en la consola de Firebase (Firestore Database > Datos).
- Editar y eliminar: el documento se actualiza o desaparece.
- Botón de nube > **Subir todo a Firebase**: la nube queda igual que el dispositivo.
- Botón de nube > **Descargar de Firebase**: trae lo que falte (por ejemplo, en otro simulador).
