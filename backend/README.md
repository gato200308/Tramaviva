# Backend local de Tramaviva

## Requisitos

PHP CLI con `pdo_mysql`, `fileinfo`, MariaDB y `curl`.

## Primera instalación

1. Copia `.env.example` como `.env`, genera una contraseña local y una clave
   aleatoria de al menos 32 bytes para `APP_KEY`. No compartas ni subas `.env`:

   ```bash
   cp .env.example .env
   chmod 600 .env
   nano .env
   ```

2. Crea la base y el usuario dedicado. Usa en `IDENTIFIED BY` el mismo valor
   configurado en `DB_PASSWORD`:

   ```bash
   sudo mariadb
   ```

   ```sql
   CREATE DATABASE tramaviva_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
   CREATE USER 'tramaviva_app'@'127.0.0.1' IDENTIFIED BY '<clave-local>';
   GRANT ALL PRIVILEGES ON tramaviva_dev.* TO 'tramaviva_app'@'127.0.0.1';
   EXIT;
   ```

3. Importa el esquema y los datos ficticios iniciales:

   ```bash
   mariadb -h 127.0.0.1 -u tramaviva_app -p tramaviva_dev < database/schema.sql
   mariadb -h 127.0.0.1 -u tramaviva_app -p tramaviva_dev < database/seed.sql
   ```

4. Para una base ya existente, respáldala fuera del repositorio antes de
   aplicar una migración. Las migraciones de seguridad no eliminan tablas ni
   filas.

## Iniciar la API

Desde `backend/`, inicia siempre el servidor con el router de seguridad para
bloquear archivos privados también con el servidor integrado de PHP:

```bash
php -S 127.0.0.1:8000 -t . router.php
```

Comprueba el catálogo:

```bash
curl http://127.0.0.1:8000/products/list.php
```

## Pruebas de seguridad

Las pruebas usan únicamente la base ficticia `tramaviva_test`. Crea un usuario
separado con permisos solo sobre esa base y usa la misma contraseña en
`.env.test`:

```bash
cp .env.test.example .env.test
chmod 600 .env.test
nano .env.test
sudo mariadb
```

```sql
CREATE DATABASE tramaviva_test CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER 'tramaviva_test_app'@'127.0.0.1' IDENTIFIED BY '<clave-de-pruebas>';
GRANT ALL PRIVILEGES ON tramaviva_test.* TO 'tramaviva_test_app'@'127.0.0.1';
EXIT;
```

La suite crea el esquema y el seed si aún no existen. Para generar un respaldo
privado antes de que pruebe y aplique las migraciones, indica una ruta fuera
del repositorio:

```bash
TRAMAVIVA_TEST_BACKUP=/ruta/segura/tramaviva_test_antes.sql \
  bash tests/security.sh
```

La suite no borra la base de pruebas; sus fixtures son ficticios y se pueden
reutilizar al volver a correrla.

## Solicitudes para vender

Los usuarios envían solicitudes desde **Cuenta > Quiero vender**. Solo se puede
mantener una solicitud pendiente por usuario; rechazarla conserva el rol y
permite volver a solicitar. La aplicación nunca asigna el rol vendedor.

Antes de aplicar la migración en una base existente, guarda una copia fuera del
repositorio. Por ejemplo:

```bash
mariadb-dump -h 127.0.0.1 -u tramaviva_app -p tramaviva_dev \
  > /ruta/segura/tramaviva_antes_solicitudes.sql
mariadb -h 127.0.0.1 -u tramaviva_app -p tramaviva_dev \
  < database/migrations/20261227_seller_applications.sql
```

La migración crea una tabla nueva y conserva los registros existentes. Para
revisar solicitudes, ejecuta desde `backend/`:

```bash
php scripts/seller_applications.php list pending
php scripts/seller_applications.php approve 12
php scripts/seller_applications.php reject 13 "Faltan ejemplos del trabajo artesanal."
```

El script solo se ejecuta por CLI y pide escribir `SI` antes de aprobar o
rechazar. Aprobar actualiza el estado y el rol dentro de una transacción;
rechazar guarda el motivo opcional y mantiene el rol actual. Después de una
aprobación, el usuario debe cerrar sesión e iniciarla de nuevo para que la app
cargue el nuevo rol.
