# Controles de seguridad del backend

Este documento describe controles técnicos inspirados en los controles del
Anexo A de ISO/IEC 27001:2022. No constituye una auditoría ni afirma que
Tramaviva esté certificado en ISO 27001.

## Controles implementados

| Control | Qué se implementó |
| --- | --- |
| 5.34 — Privacidad y protección de PII | Los identificadores usados por el limitador se guardan como HMAC; no se registran contraseñas, tokens ni cuerpos de autenticación. Las consultas de pedidos, perfil, favoritos, pagos y envíos se limitan al usuario de la sesión. No se guardan PAN ni CVV. |
| 8.5 — Autenticación segura | `password_hash`/`password_verify`; registro público asigna solo rol `usuario`; sesión aleatoria de 256 bits con vencimiento de 8 horas; solo el SHA-256 del token se guarda en `auth_sessions`; Bearer token, revocación por logout y cambio de contraseña; 5 fallos por identidad/IP en 15 minutos provocan bloqueo de 15 minutos. |
| 8.15 — Registro de eventos | Los errores registran un evento y el tipo de excepción, sin mensajes SQL, contraseñas ni tokens. El servidor integrado registra solicitudes y códigos, no cabeceras Bearer ni cuerpos. |
| 8.24 — Uso de criptografía | Contraseñas con `password_hash`; tokens de sesión con `random_bytes` y hash SHA-256; HMAC-SHA-256 para pseudonimizar la clave del limitador. |
| 8.25 — Desarrollo seguro | Helpers comunes, migración aditiva, suite repetible sobre `tramaviva_test`, fixtures ficticios y separación del entorno de desarrollo. |
| 8.26 — Requisitos de seguridad de aplicaciones | Las escrituras requieren sesión; los productos requieren rol vendedor y propiedad; los IDs de usuario/vendedor se derivan del token; se valida el payload y se filtran los datos de respuesta. |
| 8.28 — Codificación segura | PDO con consultas preparadas y prepares nativos; validación de tipos, límites e imágenes por MIME y contenido; nombres aleatorios de archivos; errores genéricos para clientes; rutas privadas bloqueadas en router PHP y Apache. |

## Cambios de base de datos

La migración `database/migrations/20261226_auth_security.sql` agrega la ruta
de foto de perfil, la tabla `auth_sessions` y `login_rate_limits`. Es aditiva:
no elimina tablas, columnas ni filas.

Antes de aplicarla a `tramaviva_dev`, se guardó una copia privada fuera del
repositorio en `~/respaldos_tramaviva/`. La migración se aplica una sola vez:

```bash
cd backend
mariadb -h 127.0.0.1 -u tramaviva_app -p tramaviva_dev \
  < database/migrations/20261226_auth_security.sql
```

No importes volcados antiguos. La suite de integración usa una base y un usuario
separados: `tramaviva_test` y `tramaviva_test_app`.

## Ejecutar las pruebas

Configura `.env.test` con credenciales de `tramaviva_test` y ejecuta:

```bash
bash tests/security.sh
```

La suite comprueba login correcto/incorrecto, ausencia del hash en la respuesta,
hash del token persistido, límite de intentos, rutas protegidas sin token,
prohibición de autoasignarse vendedor, propiedad de productos, rechazo de PAN y
CVV, rechazo de archivos que no son imágenes, revocación por logout y acceso
HTTP a `.env`, `database/`, `docs/`, `scripts/` y `tests/` usando `php -S` con
`router.php`. Los datos de prueba se conservan únicamente en la base de pruebas.

Para ascender un usuario se utiliza `php scripts/promote_seller.php correo`;
el programa verifica que corre en CLI y pide confirmación interactiva. La ruta
web de `scripts/` está denegada.

## Pendientes

- HTTPS y gestión de certificados antes de cualquier acceso fuera de localhost.
- Revisión del despliegue, permisos del servidor web, secretos y copias de
  seguridad en el entorno de producción.
- Integración con un proveedor de pagos tokenizado si se habilitan cobros con
  tarjeta; la API actual solo conserva metadatos seguros.
- Política y tarea operativa de retención/limpieza de sesiones vencidas y
  entradas antiguas del limitador.
- Revisión independiente de seguridad antes de producción. No se afirma
  certificación ni conformidad ISO/IEC 27001.
