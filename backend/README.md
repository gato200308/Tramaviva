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

La suite crea el esquema y el seed si aún no existen. Luego ejecútala:

```bash
bash tests/security.sh
```

La suite no borra la base de pruebas; sus fixtures son ficticios y se pueden
reutilizar al volver a correrla.

## Convertir un usuario en vendedor

La conversión no tiene endpoint web. Ejecuta el comando desde `backend/` y
confirma la operación en la consola:

```bash
php scripts/promote_seller.php correo@ejemplo.com
```
