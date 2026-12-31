#!/usr/bin/env bash
set -euo pipefail

BACKEND="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$BACKEND/.env.test"
PORT="${TEST_HTTP_PORT:-18081}"
BASE_URL="http://127.0.0.1:$PORT"
TEST_DB_BACKUP="${TRAMAVIVA_TEST_BACKUP:-}"
RUN_ID="$(date +%s%N)"
TEMP_DIR="$(mktemp -d)"
SERVER_PID=""
PASSED=0

cleanup() {
    if [[ -n "$SERVER_PID" ]] && kill -0 "$SERVER_PID" 2>/dev/null; then
        kill "$SERVER_PID"
        wait "$SERVER_PID" 2>/dev/null || true
    fi
    rm -rf -- "$TEMP_DIR"
}
trap cleanup EXIT

if [[ ! -r "$ENV_FILE" ]]; then
    echo "Falta backend/.env.test; crea la base de pruebas según docs/seguridad.md." >&2
    exit 2
fi

while IFS='=' read -r key value; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    case "$key" in
        DB_HOST|DB_PORT|DB_NAME|DB_USER|DB_PASSWORD|DB_CHARSET|APP_KEY) ;;
        *) echo "Clave de entorno de prueba no permitida." >&2; exit 2 ;;
    esac
    if [[ ! "$value" =~ ^[A-Za-z0-9_.-]+$ ]]; then
        echo "Valor de entorno de prueba inválido." >&2
        exit 2
    fi
    export "$key=$value"
done < "$ENV_FILE"

if [[ "$DB_NAME" != "tramaviva_test" ]]; then
    echo "Las pruebas solo pueden ejecutarse contra tramaviva_test." >&2
    exit 2
fi

cat > "$TEMP_DIR/mariadb.cnf" <<EOF
[client]
host=$DB_HOST
port=$DB_PORT
user=$DB_USER
password=$DB_PASSWORD
EOF
chmod 600 "$TEMP_DIR/mariadb.cnf"
db() {
    mariadb --defaults-extra-file="$TEMP_DIR/mariadb.cnf" "$DB_NAME" "$@"
}

if ss -ltn | grep -Fq "127.0.0.1:$PORT "; then
    echo "El puerto de pruebas $PORT ya está ocupado; no se detuvo ese proceso." >&2
    exit 2
fi

if [[ -n "$TEST_DB_BACKUP" ]]; then
    if [[ -e "$TEST_DB_BACKUP" ]]; then
        echo "El destino del respaldo ya existe; no se sobrescribió." >&2
        exit 2
    fi
    backup_directory="$(dirname "$TEST_DB_BACKUP")"
    mkdir -p -- "$backup_directory"
    if ! (umask 077; mariadb-dump \
        --defaults-extra-file="$TEMP_DIR/mariadb.cnf" \
        --single-transaction --routines --triggers "$DB_NAME" \
        > "$TEST_DB_BACKUP"); then
        echo "No se pudo crear el respaldo en $TEST_DB_BACKUP; la base no fue modificada." >&2
        exit 2
    fi
    chmod 600 "$TEST_DB_BACKUP"
    if [[ ! -s "$TEST_DB_BACKUP" ]]; then
        echo "El respaldo en $TEST_DB_BACKUP está vacío; la base no fue modificada." >&2
        exit 2
    fi
    echo "Respaldo previo creado: $TEST_DB_BACKUP"
fi

db \
    -N -e "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'auth_sessions';" \
    > "$TEMP_DIR/schema_count"
if [[ "$(cat "$TEMP_DIR/schema_count")" == "0" ]]; then
    db < "$BACKEND/database/schema.sql"
fi
users_before_migration="$(db -N -e 'SELECT COUNT(*) FROM usuarios;')"
db < "$BACKEND/database/migrations/20261227_seller_applications.sql"
db < "$BACKEND/database/migrations/20261227_seller_applications.sql"
applications_before_migration="$(db -N -e 'SELECT COUNT(*) FROM seller_applications;')"
db < "$BACKEND/database/migrations/20261230_admin_seller_reviews.sql"
db < "$BACKEND/database/migrations/20261230_admin_seller_reviews.sql"
users_after_migration="$(db -N -e 'SELECT COUNT(*) FROM usuarios;')"
applications_after_migration="$(db -N -e 'SELECT COUNT(*) FROM seller_applications;')"
if [[ "$users_before_migration" != "$users_after_migration" ]]; then
    echo "FALLÓ: la migración modificó los usuarios existentes." >&2
    exit 1
fi
if [[ "$applications_before_migration" != "$applications_after_migration" ]]; then
    echo "FALLÓ: la migración modificó las solicitudes existentes." >&2
    exit 1
fi

db \
    -N -e "SELECT COUNT(*) FROM usuarios WHERE correo = 'taller@tramaviva.local';" \
    > "$TEMP_DIR/seed_count"
if [[ "$(cat "$TEMP_DIR/seed_count")" == "0" ]]; then
    db < "$BACKEND/database/seed.sql"
fi

(cd "$BACKEND" && exec php tests/prepare_fixtures.php) > "$TEMP_DIR/fixtures.log"

cd "$BACKEND"
php -S "127.0.0.1:$PORT" -t . router.php > "$TEMP_DIR/server.log" 2>&1 &
SERVER_PID=$!

ready=0
for _ in $(seq 1 40); do
    if curl -sS --max-time 1 -o /dev/null "$BASE_URL/products/list.php" 2>/dev/null; then
        ready=1
        break
    fi
    sleep 0.25
done
if [[ "$ready" != "1" ]]; then
    echo "No inició el servidor de prueba." >&2
    exit 1
fi

request() {
    local method="$1" path="$2" output="$3" body="${4:-}" token="${5:-}"
    local args=(-sS --max-time 5 -X "$method" -o "$output" -w '%{http_code}')
    if [[ -n "$body" ]]; then
        args+=(-H 'Content-Type: application/json' --data-binary "$body")
    fi
    if [[ -n "$token" ]]; then
        args+=(-H "Authorization: Bearer $token")
    fi
    curl "${args[@]}" "$BASE_URL$path"
}

assert_status() {
    local expected="$1" actual="$2" file="$3"
    if [[ "$actual" != "$expected" ]]; then
        echo "FALLÓ: esperado HTTP $expected, recibido $actual ($(basename "$file"))." >&2
        exit 1
    fi
    python3 - "$file" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="utf-8") as response_file:
    json.load(response_file)
PY
    PASSED=$((PASSED + 1))
}

owner_login='{"correo":"taller@tramaviva.local","contrasena":"tramaviva-demo-2026"}'
status="$(request POST /auth/login.php "$TEMP_DIR/owner_login.json" "$owner_login")"
assert_status 200 "$status" "$TEMP_DIR/owner_login.json"
OWNER_TOKEN="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["token"])' "$TEMP_DIR/owner_login.json")"
python3 - "$TEMP_DIR/owner_login.json" <<'PY'
import json
import sys
from datetime import datetime, timezone
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["success"] is True
assert data["user"]["rol"] == "vendedor"
assert "contrasena" not in data["user"]
assert len(data["token"]) == 64
expires_at = datetime.fromisoformat(data["expires_at"])
remaining = (expires_at - datetime.now(timezone.utc)).total_seconds()
assert 7 * 3600 + 59 * 60 <= remaining <= 8 * 3600 + 60
PY
echo "PASS login correcto: token presente, usuario sin hash."
token_hash_count="$(cd "$BACKEND" && SECURITY_TEST_TOKEN="$OWNER_TOKEN" php -r '
require "auth/db.php";
$stmt = $conn->prepare("SELECT COUNT(*) FROM auth_sessions WHERE token_hash = :hash");
$stmt->execute(["hash" => hash("sha256", getenv("SECURITY_TEST_TOKEN"))]);
echo $stmt->fetchColumn();
')"
if [[ "$token_hash_count" != "1" ]]; then
    echo "FALLÓ: la sesión no quedó almacenada únicamente como hash." >&2
    exit 1
fi
echo "PASS almacenamiento de sesión: la base contiene el hash, no el token."

bad_login='{"correo":"taller@tramaviva.local","contrasena":"incorrecta"}'
status="$(request POST /auth/login.php "$TEMP_DIR/bad_login.json" "$bad_login")"
assert_status 401 "$status" "$TEMP_DIR/bad_login.json"
if grep -Eq 'contrasena|password_hash|token' "$TEMP_DIR/bad_login.json"; then
    echo "FALLÓ: respuesta de login fallido expone datos sensibles." >&2
    exit 1
fi
echo "PASS login incorrecto: HTTP 401, sin hash ni token."

UNAUTH_COUNT=0
for route in \
    'GET /products/list_by_vendedor.php' \
    'POST /products/add.php' \
    'PUT /products/update.php' \
    'DELETE /products/delete.php' \
    'POST /auth/edit_profile.php' \
    'GET /auth/seller_application.php' \
    'GET /auth/admin_seller_applications.php' \
    'POST /auth/admin_seller_applications.php' \
    'POST /orders/create.php' \
    'GET /orders/list.php' \
    'POST /favoritos/add.php' \
    'DELETE /favoritos/delete.php' \
    'GET /metodos_pago/list.php' \
    'POST /metodos_pago/add.php' \
    'DELETE /metodos_pago/delete.php' \
    'POST /envios/list_by_user.php'; do
    read -r method path <<< "$route"
    status="$(request "$method" "$path" "$TEMP_DIR/unauthorized.json")"
    assert_status 401 "$status" "$TEMP_DIR/unauthorized.json"
    UNAUTH_COUNT=$((UNAUTH_COUNT + 1))
done
status="$(request POST /auth/seller_application.php "$TEMP_DIR/unauthorized.json" '{}')"
assert_status 401 "$status" "$TEMP_DIR/unauthorized.json"
echo "PASS acceso sin token: $UNAUTH_COUNT rutas protegidas responden HTTP 401."

run_email="registro-$RUN_ID@tramaviva.local"
register_body="$(printf '{"nombre":"Usuario de prueba","correo":"%s","contrasena":"usuario-pruebas-2026","rol":"vendedor"}' "$run_email")"
status="$(request POST /auth/register.php "$TEMP_DIR/register.json" "$register_body")"
assert_status 201 "$status" "$TEMP_DIR/register.json"
db -N -e "SELECT rol FROM usuarios WHERE correo = '$run_email';" > "$TEMP_DIR/role"
if [[ "$(cat "$TEMP_DIR/role")" != "usuario" ]]; then
    echo "FALLÓ: registro público pudo asignar rol vendedor." >&2
    exit 1
fi
forged_admin_email="registro-admin-$RUN_ID@tramaviva.local"
forged_admin_body="$(printf '{"nombre":"Admin no autorizado","correo":"%s","contrasena":"usuario-pruebas-2026","rol":"admin"}' "$forged_admin_email")"
status="$(request POST /auth/register.php "$TEMP_DIR/register_admin.json" "$forged_admin_body")"
assert_status 201 "$status" "$TEMP_DIR/register_admin.json"
if [[ "$(db -N -e "SELECT rol FROM usuarios WHERE correo = '$forged_admin_email';")" != "usuario" ]]; then
    echo "FALLÓ: el registro público pudo asignar rol admin." >&2
    exit 1
fi
echo "PASS registro con rol admin solicitado: cuenta queda como usuario."
status="$(request POST /auth/login.php "$TEMP_DIR/regular_login.json" \
    "$(printf '{"correo":"%s","contrasena":"usuario-pruebas-2026"}' "$run_email")")"
assert_status 200 "$status" "$TEMP_DIR/regular_login.json"
REGULAR_TOKEN="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["token"])' "$TEMP_DIR/regular_login.json")"
status="$(request POST /products/add.php "$TEMP_DIR/regular_create.json" \
    '{"nombre":"No autorizado","descripcion":"test","precio":1,"stock":1}' "$REGULAR_TOKEN")"
assert_status 403 "$status" "$TEMP_DIR/regular_create.json"
echo "PASS registro con rol vendedor: cuenta queda como usuario y no puede crear productos."
application_body='{"nombre_taller":"Tejidos de prueba","ciudad":"Tunja","artesanias":"Tejidos y cestería"}'
status="$(request POST /auth/seller_application.php "$TEMP_DIR/application.json" \
    "$application_body" "$REGULAR_TOKEN")"
assert_status 201 "$status" "$TEMP_DIR/application.json"
application_id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["solicitud"]["id"])' "$TEMP_DIR/application.json")"
if [[ "$(db -N -e "SELECT rol FROM usuarios WHERE correo = '$run_email';")" != "usuario" ]]; then
    echo "FALLÓ: enviar una solicitud cambió el rol del usuario." >&2
    exit 1
fi
status="$(request GET /auth/seller_application.php "$TEMP_DIR/application_status.json" '' "$REGULAR_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/application_status.json"
python3 - "$TEMP_DIR/application_status.json" <<'PY'
import json
import sys
application = json.load(open(sys.argv[1], encoding="utf-8"))["solicitud"]
assert application["status"] == "pending"
assert application["workshop_name"] == "Tejidos de prueba"
PY
status="$(request POST /auth/seller_application.php "$TEMP_DIR/duplicate_application.json" \
    "$application_body" "$REGULAR_TOKEN")"
assert_status 409 "$status" "$TEMP_DIR/duplicate_application.json"
php scripts/seller_applications.php list pending > "$TEMP_DIR/pending_applications.log"
if ! grep -Fq "#$application_id | pending | $run_email" "$TEMP_DIR/pending_applications.log"; then
    echo "FALLÓ: el script de consola no listó la solicitud pendiente." >&2
    exit 1
fi
admin_email="admin-$RUN_ID@tramaviva.local"
admin_body="$(printf '{"nombre":"Admin de prueba","correo":"%s","contrasena":"usuario-pruebas-2026"}' "$admin_email")"
status="$(request POST /auth/register.php "$TEMP_DIR/admin_register.json" "$admin_body")"
assert_status 201 "$status" "$TEMP_DIR/admin_register.json"
printf 'SI\n' | php scripts/set_admin.php "$admin_email" > "$TEMP_DIR/set_admin.log"
if [[ "$(db -N -e "SELECT rol FROM usuarios WHERE correo = '$admin_email';")" != "admin" ]]; then
    echo "FALLÓ: el script CLI no asignó el rol admin." >&2
    exit 1
fi
status="$(request POST /auth/login.php "$TEMP_DIR/admin_login.json" \
    "$(printf '{"correo":"%s","contrasena":"usuario-pruebas-2026"}' "$admin_email")")"
assert_status 200 "$status" "$TEMP_DIR/admin_login.json"
ADMIN_TOKEN="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["token"])' "$TEMP_DIR/admin_login.json")"
admin_id="$(db -N -e "SELECT id FROM usuarios WHERE correo = '$admin_email';")"
for method in GET POST; do
    status="$(request "$method" /auth/admin_seller_applications.php \
        "$TEMP_DIR/regular_admin_access.json" \
        '{"id":1,"accion":"reject","motivo":"No autorizado"}' "$REGULAR_TOKEN")"
    assert_status 403 "$status" "$TEMP_DIR/regular_admin_access.json"
done
status="$(request GET /auth/admin_seller_applications.php \
    "$TEMP_DIR/admin_applications.json" '' "$ADMIN_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/admin_applications.json"
python3 - "$TEMP_DIR/admin_applications.json" "$application_id" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1], encoding="utf-8"))
assert payload["success"] is True
application = next(
    item for item in payload["solicitudes"]
    if str(item["id"]) == sys.argv[2]
)
assert application["status"] == "pending"
assert "contrasena" not in application
assert "token" not in application
PY
status="$(request POST /auth/admin_seller_applications.php \
    "$TEMP_DIR/admin_reject.json" \
    "$(printf '{"id":%s,"accion":"reject","motivo":"Faltan ejemplos."}' "$application_id")" \
    "$ADMIN_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/admin_reject.json"
review_audit="$(db -N -e "SELECT CONCAT(status, '|', reviewed_by, '|', (reviewed_at IS NOT NULL), '|', review_note) FROM seller_applications WHERE id = $application_id;")"
if [[ "$review_audit" != "rejected|$admin_id|1|Faltan ejemplos." ]]; then
    echo "FALLÓ: el rechazo no guardó revisor, fecha y motivo." >&2
    exit 1
fi
echo "PASS panel admin: usuario normal recibe 403; admin lista y rechaza con auditoría."
if [[ "$(db -N -e "SELECT rol FROM usuarios WHERE correo = '$run_email';")" != "usuario" ]]; then
    echo "FALLÓ: rechazar una solicitud cambió el rol del usuario." >&2
    exit 1
fi
status="$(request GET /auth/seller_application.php "$TEMP_DIR/rejected_application.json" '' "$REGULAR_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/rejected_application.json"
python3 - "$TEMP_DIR/rejected_application.json" <<'PY'
import json
import sys
application = json.load(open(sys.argv[1], encoding="utf-8"))["solicitud"]
assert application["status"] == "rejected"
assert application["review_note"] == "Faltan ejemplos."
PY

status="$(request POST /auth/seller_application.php "$TEMP_DIR/resubmitted_application.json" \
    "$application_body" "$REGULAR_TOKEN")"
assert_status 201 "$status" "$TEMP_DIR/resubmitted_application.json"
application_id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["solicitud"]["id"])' "$TEMP_DIR/resubmitted_application.json")"
status="$(request POST /auth/admin_seller_applications.php \
    "$TEMP_DIR/admin_approve.json" \
    "$(printf '{"id":%s,"accion":"approve","motivo":"Taller verificado."}' "$application_id")" \
    "$ADMIN_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/admin_approve.json"
db -N -e "SELECT rol FROM usuarios WHERE correo = '$run_email';" > "$TEMP_DIR/promoted_role"
if [[ "$(cat "$TEMP_DIR/promoted_role")" != "vendedor" ]]; then
    echo "FALLÓ: aprobar la solicitud no convirtió al usuario de prueba." >&2
    exit 1
fi
status="$(request GET /auth/seller_application.php "$TEMP_DIR/approved_application.json" '' "$REGULAR_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/approved_application.json"
python3 - "$TEMP_DIR/approved_application.json" <<'PY'
import json
import sys
application = json.load(open(sys.argv[1], encoding="utf-8"))["solicitud"]
assert application["status"] == "approved"
assert application["review_note"] == "Taller verificado."
PY
review_audit="$(db -N -e "SELECT CONCAT(status, '|', reviewed_by, '|', (reviewed_at IS NOT NULL), '|', review_note) FROM seller_applications WHERE id = $application_id;")"
if [[ "$review_audit" != "approved|$admin_id|1|Taller verificado." ]]; then
    echo "FALLÓ: la aprobación no guardó revisor, fecha y motivo." >&2
    exit 1
fi
status="$(request POST /auth/seller_application.php "$TEMP_DIR/seller_resubmit.json" \
    "$application_body" "$REGULAR_TOKEN")"
assert_status 403 "$status" "$TEMP_DIR/seller_resubmit.json"
status="$(request POST /auth/login.php "$TEMP_DIR/promoted_login.json" \
    "$(printf '{"correo":"%s","contrasena":"usuario-pruebas-2026"}' "$run_email")")"
assert_status 200 "$status" "$TEMP_DIR/promoted_login.json"
python3 - "$TEMP_DIR/promoted_login.json" <<'PY'
import json
import sys
assert json.load(open(sys.argv[1], encoding="utf-8"))["user"]["rol"] == "vendedor"
PY
PASSED=$((PASSED + 1))
echo "PASS solicitud de venta: pendiente única; solo la aprobación admin asigna rol vendedor."

cli_email="admin-cli-test-$RUN_ID@tramaviva.local"
cli_body="$(printf '{"nombre":"Usuario para revisión CLI","correo":"%s","contrasena":"usuario-pruebas-2026"}' "$cli_email")"
status="$(request POST /auth/register.php "$TEMP_DIR/cli_register.json" "$cli_body")"
assert_status 201 "$status" "$TEMP_DIR/cli_register.json"
status="$(request POST /auth/login.php "$TEMP_DIR/cli_login.json" \
    "$(printf '{"correo":"%s","contrasena":"usuario-pruebas-2026"}' "$cli_email")")"
assert_status 200 "$status" "$TEMP_DIR/cli_login.json"
CLI_TOKEN="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["token"])' "$TEMP_DIR/cli_login.json")"
status="$(request POST /auth/seller_application.php "$TEMP_DIR/cli_application.json" \
    "$application_body" "$CLI_TOKEN")"
assert_status 201 "$status" "$TEMP_DIR/cli_application.json"
cli_application_id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["solicitud"]["id"])' "$TEMP_DIR/cli_application.json")"
printf 'SI\n' | php scripts/seller_applications.php reject "$cli_application_id" \
    "$admin_email" 'Revisión de consola.' > "$TEMP_DIR/cli_rejection.log"
cli_review_audit="$(db -N -e "SELECT CONCAT(status, '|', reviewed_by, '|', (reviewed_at IS NOT NULL), '|', review_note) FROM seller_applications WHERE id = $cli_application_id;")"
if [[ "$cli_review_audit" != "rejected|$admin_id|1|Revisión de consola." ]]; then
    echo "FALLÓ: la revisión CLI no guardó revisor, fecha y motivo." >&2
    exit 1
fi
echo "PASS revisión por consola: exige correo admin y deja auditoría."

if php scripts/promote_seller.php "$run_email" > "$TEMP_DIR/direct_promotion.log" 2>&1; then
    echo "FALLÓ: la promoción directa por consola no fue deshabilitada." >&2
    exit 1
fi
if [[ "$(db -N -e "SELECT rol FROM usuarios WHERE correo = '$run_email';")" != "vendedor" ]]; then
    echo "FALLÓ: el script antiguo cambió el rol del usuario." >&2
    exit 1
fi

foreign_id="$(db -N -e "SELECT p.id FROM productos p JOIN usuarios u ON u.id=p.vendedor_id WHERE u.correo='test-vendedor@tramaviva.local' AND p.nombre='TEST Producto de propietaria' LIMIT 1;")"
owner_two_login='{"correo":"test-vendedor@tramaviva.local","contrasena":"tramaviva-test-2026"}'
status="$(request POST /auth/login.php "$TEMP_DIR/owner_two.json" "$owner_two_login")"
assert_status 200 "$status" "$TEMP_DIR/owner_two.json"
OWNER_TWO_TOKEN="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["token"])' "$TEMP_DIR/owner_two.json")"

created_product_body="$(printf '{"nombre":"TEST Propietario %s","descripcion":"producto de prueba","precio":12.50,"stock":2,"vendedor_id":999999}' "$RUN_ID")"
status="$(request POST /products/add.php "$TEMP_DIR/create_product.json" "$created_product_body" "$OWNER_TOKEN")"
assert_status 201 "$status" "$TEMP_DIR/create_product.json"
created_product_id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$TEMP_DIR/create_product.json")"
expected_seller_id="$(db -N -e "SELECT id FROM usuarios WHERE correo='taller@tramaviva.local';")"
actual_seller_id="$(db -N -e "SELECT vendedor_id FROM productos WHERE id=$created_product_id;")"
if [[ "$actual_seller_id" != "$expected_seller_id" ]]; then
    echo "FALLÓ: el producto aceptó vendedor_id enviado por el cliente." >&2
    exit 1
fi
echo "PASS creación: vendedor_id se deriva de la sesión, no del cuerpo."

foreign_update="$(printf '{"id":%s,"nombre":"Modificado sin permiso","descripcion":"test","precio":10,"stock":1}' "$foreign_id")"
status="$(request PUT /products/update.php "$TEMP_DIR/foreign_update.json" "$foreign_update" "$OWNER_TOKEN")"
assert_status 403 "$status" "$TEMP_DIR/foreign_update.json"
foreign_name="$(db -N -e "SELECT nombre FROM productos WHERE id = $foreign_id;")"
if [[ "$foreign_name" != "TEST Producto de propietaria" ]]; then
    echo "FALLÓ: un intento ajeno modificó el producto." >&2
    exit 1
fi
echo "PASS propiedad: vendedor A no puede editar el producto de vendedor B (HTTP 403)."
(
    cd "$BACKEND"
    SECURITY_TEST_TOKEN="$OWNER_TWO_TOKEN" php -r '
        require "auth/db.php";
        $stmt = $conn->prepare("UPDATE auth_sessions SET expires_at = DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 SECOND) WHERE token_hash = :hash");
        $stmt->execute(["hash" => hash("sha256", getenv("SECURITY_TEST_TOKEN"))]);
    '
)
status="$(request GET /products/list_by_vendedor.php "$TEMP_DIR/expired.json" '' "$OWNER_TWO_TOKEN")"
assert_status 401 "$status" "$TEMP_DIR/expired.json"
echo "PASS vencimiento: una sesión expirada devuelve HTTP 401."

status="$(request POST /metodos_pago/add.php "$TEMP_DIR/card_rejected.json" \
    '{"tipo":"tarjeta","marca":"visa","ultimos_cuatro":"4242","numero_tarjeta":"4111111111111111","cvv":"123"}' "$OWNER_TOKEN")"
assert_status 400 "$status" "$TEMP_DIR/card_rejected.json"
status="$(request POST /metodos_pago/add.php "$TEMP_DIR/card_alias_rejected.json" \
    '{"tipo":"tarjeta","marca":"visa","ultimos_cuatro":"4242","alias":"4111 1111 1111 1111"}' "$OWNER_TOKEN")"
assert_status 400 "$status" "$TEMP_DIR/card_alias_rejected.json"
echo "PASS pago: PAN/CVV enviados son rechazados."

printf 'esto no es una imagen' > "$TEMP_DIR/not-an-image.txt"
status="$(curl -sS --max-time 5 -X POST -o "$TEMP_DIR/image_rejected.json" -w '%{http_code}' \
    -H "Authorization: Bearer $OWNER_TOKEN" \
    -F "imagen=@$TEMP_DIR/not-an-image.txt" "$BASE_URL/products/upload.php")"
assert_status 400 "$status" "$TEMP_DIR/image_rejected.json"
echo "PASS imagen: contenido que no es imagen rechazado."

RATE_EMAIL="limite-$RUN_ID@tramaviva.local"
for attempt in 1 2 3 4; do
    rate_body="$(printf '{"correo":"%s","contrasena":"clave-invalida"}' "$RATE_EMAIL")"
    status="$(request POST /auth/login.php "$TEMP_DIR/rate.json" "$rate_body")"
    assert_status 401 "$status" "$TEMP_DIR/rate.json"
done
rate_body="$(printf '{"correo":"%s","contrasena":"clave-invalida"}' "$RATE_EMAIL")"
status="$(request POST /auth/login.php "$TEMP_DIR/rate.json" "$rate_body")"
assert_status 429 "$status" "$TEMP_DIR/rate.json"
echo "PASS límite de intentos: 5.º intento devuelve HTTP 429."

for path in \
    '/.env' '/.env.test' '/.env.example' \
    '/database/schema.sql' '/docs/seguridad.md' \
    '/scripts/promote_seller.php' '/scripts/seller_applications.php' \
    '/scripts/set_admin.php' \
    '/tests/security.sh'; do
    status="$(curl -sS --max-time 5 -o "$TEMP_DIR/blocked.json" -w '%{http_code}' "$BASE_URL$path")"
    assert_status 404 "$status" "$TEMP_DIR/blocked.json"
done
echo "PASS php -S con router: .env, database/, docs/ y scripts/tests bloqueados."

status="$(request POST /auth/logout.php "$TEMP_DIR/logout.json" '' "$OWNER_TOKEN")"
assert_status 200 "$status" "$TEMP_DIR/logout.json"
status="$(request GET /products/list_by_vendedor.php "$TEMP_DIR/revoked.json" '' "$OWNER_TOKEN")"
assert_status 401 "$status" "$TEMP_DIR/revoked.json"
echo "PASS logout: token revocado ya no concede acceso."
for token in "$REGULAR_TOKEN"; do
    status="$(request POST /auth/logout.php "$TEMP_DIR/other_logout.json" '' "$token")"
    assert_status 200 "$status" "$TEMP_DIR/other_logout.json"
done

if grep -Fq "$OWNER_TOKEN" "$TEMP_DIR/server.log" \
    || grep -Fq 'tramaviva-demo-2026' "$TEMP_DIR/server.log" \
    || grep -Fq 'password_hash' "$TEMP_DIR/server.log"; then
    echo "FALLÓ: un secreto apareció en el log del servidor." >&2
    exit 1
fi
echo "PASS logs: no contienen token, contraseña ni hash."
echo "Resultado: $PASSED comprobaciones completadas; base aislada: tramaviva_test."
