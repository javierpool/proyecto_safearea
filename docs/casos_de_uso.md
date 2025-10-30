# Casos de uso y Reglas de negocio

## Alcance
Aplicación SafeArea: autenticación, perfil, gestión de reportes, chat comunitario y moderación.

## Actores
- Usuario: Persona registrada que reporta y consulta incidentes.
- Administrador: Usuario con permisos de moderación (en esta versión, los creadores pueden eliminar sus propios reportes).

## Suposiciones
- Autenticación por correo y contraseña con Firebase Auth.
- Persistencia en Cloud Firestore (`users`, `reports`, `chats/global/messages`).

---

## RF-01 Registro de usuario
- Actor: Usuario
- Precondición: No haber iniciado sesión.
- Flujo básico:
  1. El usuario abre “Crear cuenta”.
  2. Ingresa nombre, email, contraseña y teléfono (opcional).
  3. El sistema valida datos obligatorios y formato de email.
  4. El sistema crea la cuenta en Firebase Auth y el documento en `users/{uid}`.
  5. Se confirma el registro.
- Excepciones:
  - Email ya registrado; error de red.

## RF-02 Inicio de sesión
- Actor: Usuario
- Precondición: Cuenta existente.
- Flujo básico:
  1. Ingresa email y contraseña.
  2. El sistema autentica con Auth.
  3. Si no existe `users/{uid}`, se crea automáticamente.
  4. Se navega al Home.
- Excepciones: Credenciales inválidas; cuenta deshabilitada.

## RF-03 Perfil de usuario
- Actor: Usuario
- Precondición: Sesión iniciada.
- Flujo básico:
  1. Abre “Mi Perfil”.
  2. Edita nombre, teléfono y URL de foto.
  3. Guarda cambios; se actualiza `users/{uid}`.
- Excepciones: Validación fallida; error de red.

## RF-04 Cierre de sesión
- Actor: Usuario
- Flujo básico: Toca “Cerrar sesión” → confirma → se cierra sesión y se navega al Login limpiando el historial.

---

## RF-05 Crear reporte
- Actor: Usuario
- Precondición: Sesión iniciada.
- Flujo básico:
  1. Abre “Nuevo reporte”.
  2. Selecciona tipo (Robo/Incendio/Emergencia/Accidente/Otro).
  3. Ingresa título, descripción y ubicación.
  4. El sistema genera ID con `doc().id` y guarda en `reports` con `createdAt`, `updatedAt`, `status='activo'`, `isActive=true`.
- Excepciones: Validación fallida; error de red.

## RF-06 Categorización
- Actor: Usuario
- Flujo básico: Selección de tipo en el formulario y filtros por tipo en la lista de reportes.

## RF-07 Gestión de estados
- Actor: Usuario (creador)
- Precondición: Ser dueño del reporte.
- Flujo básico: En detalle, cambiar entre `activo`, `en_proceso`, `resuelto`; se actualiza `status` y `updatedAt`.

## RF-08 Edición de reportes
- Actor: Usuario (creador)
- Precondiciones: Dueño del reporte y dentro de 24h desde `createdAt`.
- Flujo básico: Abrir “Editar” → modificar campos → guardar.
- Reglas aplicadas: Si >24h, se bloquea en servicio y se muestra aviso en UI.

## RF-09 Listado de reportes
- Actor: Usuario
- Flujo básico: Ver lista en tiempo real con filtros por tipo y estado; excluye `isActive=false`.
- Notas: Puede requerir índices compuestos en Firestore.

## RF-10 Chat grupal
- Actor: Usuario
- Flujo básico: Ver historial, enviar mensajes de texto; long-press para reportar mensaje.
- Persistencia: `chats/global/messages` ordenado por `createdAt`.

## RF-17 Moderación de reportes
- Actor: Creador o Administrador
- Flujo básico: En detalle, “Eliminar” → confirmación → eliminación lógica (`isActive=false`).

---

## Reglas de negocio (RN)

### RN-01 Registro único de usuario
- Cada usuario debe tener un correo único: garantizado por Firebase Auth.

### RN-02 Validación de datos obligatorios
- Formularios de registro, inicio y creación/edición de reportes validan campos requeridos y formatos (email, mínimos de longitud, etc.).

### RN-03 Edición limitada de reportes
- Solo se permite editar durante las primeras 24 horas desde `createdAt`.
- Aplicado en `ReportService.updateReport()` con verificación y mensaje de error; UI bloquea el botón y muestra aviso.

### RN-04 Protección de datos personales
- Para no dueños, la ubicación se enmascara en lista y detalle (se ocultan dígitos y se muestra solo zona general).
- El dueño visualiza la ubicación completa.

---

## Trazabilidad a la implementación
- Autenticación y perfil: `AuthService`, `LoginScreen`, `RegisterScreen`, `ProfileScreen`, navegación en `HomeScreen`.
- Reportes: `ReportService`, `ReportsScreen`, `AddReportScreen`, `EditReportScreen`, `ReportDetailScreen`, `ReportCard`.
- Chat: `ChatService`, `ChatScreen`.
- Moderación: `softDeleteReport` en `ReportService` y acción en `ReportDetailScreen`.

## Consideraciones futuras
- RF-11 envío de imágenes y RF-13 notificaciones push requieren `firebase_storage` y `firebase_messaging`.
- Roles de administrador: añadir campo `role` en `users` y proteger acciones con reglas de seguridad.
