<?php

function api_json(int $status, array $payload): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function api_method(array $allowed): void
{
    if (!in_array($_SERVER['REQUEST_METHOD'] ?? '', $allowed, true)) {
        api_json(405, ['success' => false, 'message' => 'Método no permitido.']);
    }
}

function api_input(): array
{
    $contentType = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? ''));
    if ($_POST !== [] || str_starts_with($contentType, 'multipart/form-data')
        || str_starts_with($contentType, 'application/x-www-form-urlencoded')) {
        return $_POST;
    }

    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }

    $data = json_decode($raw, true);
    if (!is_array($data)) {
        api_json(400, ['success' => false, 'message' => 'Solicitud inválida.']);
    }

    return $data;
}

function api_bearer_token(): ?string
{
    $authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if ($authorization === '' && function_exists('getallheaders')) {
        $headers = getallheaders();
        $authorization = $headers['Authorization'] ?? $headers['authorization'] ?? '';
    }

    if (!is_string($authorization)
        || preg_match('/^Bearer ([a-f0-9]{64})$/i', trim($authorization), $matches) !== 1) {
        return null;
    }

    return strtolower($matches[1]);
}

function api_require_user(PDO $conn, ?string $requiredRole = null): array
{
    $token = api_bearer_token();
    if ($token === null) {
        api_json(401, ['success' => false, 'message' => 'Autenticación requerida.']);
    }

    $stmt = $conn->prepare(
        'SELECT s.user_id, u.rol
         FROM auth_sessions s
         INNER JOIN usuarios u ON u.id = s.user_id
         WHERE s.token_hash = :token_hash
           AND s.revoked_at IS NULL
           AND s.expires_at > UTC_TIMESTAMP()
         LIMIT 1'
    );
    $stmt->execute(['token_hash' => hash('sha256', $token)]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$user) {
        api_json(401, ['success' => false, 'message' => 'Sesión inválida o vencida.']);
    }

    if ($requiredRole !== null && $user['rol'] !== $requiredRole) {
        api_json(403, ['success' => false, 'message' => 'Permisos insuficientes.']);
    }

    return [
        'id' => (int) $user['user_id'],
        'rol' => $user['rol'],
    ];
}

function api_issue_session(PDO $conn, int $userId, int $hours = 8): array
{
    $token = bin2hex(random_bytes(32));
    $expiresAt = new DateTimeImmutable('now', new DateTimeZone('UTC'));
    $expiresAt = $expiresAt->modify('+' . $hours . ' hours');

    $stmt = $conn->prepare(
        'INSERT INTO auth_sessions (user_id, token_hash, created_at, expires_at)
         VALUES (:user_id, :token_hash, UTC_TIMESTAMP(), :expires_at)'
    );
    $stmt->execute([
        'user_id' => $userId,
        'token_hash' => hash('sha256', $token),
        'expires_at' => $expiresAt->format('Y-m-d H:i:s'),
    ]);

    return [
        'token' => $token,
        'expires_at' => $expiresAt->format(DateTimeInterface::ATOM),
    ];
}

function api_require_id(mixed $value): int
{
    $id = filter_var($value, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($id === false) {
        api_json(400, ['success' => false, 'message' => 'Identificador inválido.']);
    }

    return $id;
}

function api_require_product_owner(PDO $conn, int $productId, int $sellerId): void
{
    $stmt = $conn->prepare('SELECT vendedor_id FROM productos WHERE id = :id');
    $stmt->execute(['id' => $productId]);
    $ownerId = $stmt->fetchColumn();

    if ($ownerId === false) {
        api_json(404, ['success' => false, 'message' => 'Producto no encontrado.']);
    }
    if ((int) $ownerId !== $sellerId) {
        api_json(403, ['success' => false, 'message' => 'No tienes permiso para modificar este producto.']);
    }
}

function api_product_fields(array $data): array
{
    $name = $data['nombre'] ?? null;
    $description = $data['descripcion'] ?? '';
    $price = $data['precio'] ?? null;
    $stock = filter_var(
        $data['stock'] ?? null,
        FILTER_VALIDATE_INT,
        ['options' => ['min_range' => 0, 'max_range' => 100000]]
    );

    if (!is_string($name) || trim($name) === '' || strlen(trim($name)) > 100
        || !is_string($description) || strlen($description) > 5000
        || !is_numeric($price) || !is_finite((float) $price)
        || (float) $price <= 0 || (float) $price > 100000000
        || $stock === false) {
        api_json(400, ['success' => false, 'message' => 'Datos de producto inválidos.']);
    }

    return [
        'nombre' => trim($name),
        'descripcion' => trim($description),
        'precio' => (float) $price,
        'stock' => $stock,
    ];
}

function api_log_failure(string $event, Throwable $exception): void
{
    error_log('api_failure event=' . $event . ' type=' . get_class($exception));
}

function api_error(): never
{
    api_json(500, ['success' => false, 'message' => 'No se pudo completar la solicitud.']);
}

function api_rate_limit_key(string $email, string $ip, string $appKey): string
{
    return hash_hmac('sha256', strtolower(trim($email)) . "\0" . $ip, $appKey);
}

function api_login_blocked(PDO $conn, string $identifierHash): bool
{
    $stmt = $conn->prepare(
        'SELECT blocked_until > UTC_TIMESTAMP()
         FROM login_rate_limits
         WHERE identifier_hash = :identifier_hash'
    );
    $stmt->execute(['identifier_hash' => $identifierHash]);

    return (bool) $stmt->fetchColumn();
}

function api_record_login_failure(PDO $conn, string $identifierHash): void
{
    $conn->beginTransaction();
    try {
        $stmt = $conn->prepare(
            'INSERT INTO login_rate_limits
                (identifier_hash, failures, window_started_at, updated_at)
             VALUES (:identifier_hash, 0, UTC_TIMESTAMP(), UTC_TIMESTAMP())
             ON DUPLICATE KEY UPDATE identifier_hash = VALUES(identifier_hash)'
        );
        $stmt->execute(['identifier_hash' => $identifierHash]);

        $stmt = $conn->prepare(
            'SELECT failures, window_started_at
             FROM login_rate_limits
             WHERE identifier_hash = :identifier_hash
             FOR UPDATE'
        );
        $stmt->execute(['identifier_hash' => $identifierHash]);
        $attempt = $stmt->fetch(PDO::FETCH_ASSOC);
        $now = new DateTimeImmutable('now', new DateTimeZone('UTC'));
        $windowStart = new DateTimeImmutable($attempt['window_started_at'], new DateTimeZone('UTC'));

        if ($windowStart <= $now->modify('-15 minutes')) {
            $failures = 1;
            $windowStart = $now;
        } else {
            $failures = (int) $attempt['failures'] + 1;
        }

        $blockedUntil = $failures >= 5
            ? $now->modify('+15 minutes')->format('Y-m-d H:i:s')
            : null;

        $stmt = $conn->prepare(
            'UPDATE login_rate_limits
             SET failures = :failures,
                 window_started_at = :window_started_at,
                 blocked_until = :blocked_until,
                 updated_at = UTC_TIMESTAMP()
             WHERE identifier_hash = :identifier_hash'
        );
        $stmt->execute([
            'failures' => $failures,
            'window_started_at' => $windowStart->format('Y-m-d H:i:s'),
            'blocked_until' => $blockedUntil,
            'identifier_hash' => $identifierHash,
        ]);
        $conn->commit();
    } catch (PDOException $exception) {
        if ($conn->inTransaction()) {
            $conn->rollBack();
        }
        throw $exception;
    }
}

function api_clear_login_failures(PDO $conn, string $identifierHash): void
{
    $stmt = $conn->prepare(
        'DELETE FROM login_rate_limits WHERE identifier_hash = :identifier_hash'
    );
    $stmt->execute(['identifier_hash' => $identifierHash]);
}

function api_save_image_upload(array $file, string $subdirectory): string
{
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK
        || !isset($file['tmp_name'], $file['size'])
        || !is_uploaded_file($file['tmp_name'])
        || $file['size'] < 1
        || $file['size'] > 5 * 1024 * 1024) {
        throw new InvalidArgumentException('Imagen inválida o demasiado grande.');
    }

    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']);
    return api_store_image_bytes(
        file_get_contents($file['tmp_name']),
        $mime,
        $subdirectory
    );
}

function api_save_base64_image(string $encoded, string $subdirectory): string
{
    if (preg_match('/^data:image\/(jpeg|png|webp);base64,/', $encoded, $matches) === 1) {
        $encoded = substr($encoded, strpos($encoded, ',') + 1);
    }

    if (strlen($encoded) > 7 * 1024 * 1024) {
        throw new InvalidArgumentException('Imagen inválida o demasiado grande.');
    }

    $bytes = base64_decode($encoded, true);
    if ($bytes === false || strlen($bytes) < 1 || strlen($bytes) > 5 * 1024 * 1024) {
        throw new InvalidArgumentException('Imagen inválida o demasiado grande.');
    }

    $mime = (new finfo(FILEINFO_MIME_TYPE))->buffer($bytes);
    return api_store_image_bytes($bytes, $mime, $subdirectory);
}

function api_store_image_bytes(string|false $bytes, string|false $mime, string $subdirectory): string
{
    $extensions = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];
    if ($bytes === false || !isset($extensions[$mime])) {
        throw new InvalidArgumentException('Formato de imagen no permitido.');
    }

    $imageInfo = getimagesizefromstring($bytes);
    if ($imageInfo === false || $imageInfo['mime'] !== $mime
        || $imageInfo[0] > 6000 || $imageInfo[1] > 6000) {
        throw new InvalidArgumentException('Contenido de imagen inválido.');
    }

    $directory = dirname(__DIR__) . '/uploads/' . $subdirectory;
    if (!is_dir($directory) && !mkdir($directory, 0750, true) && !is_dir($directory)) {
        throw new RuntimeException('No se pudo preparar el almacenamiento de imágenes.');
    }

    $filename = bin2hex(random_bytes(16)) . '.' . $extensions[$mime];
    $destination = $directory . '/' . $filename;
    if (file_put_contents($destination, $bytes, LOCK_EX) === false) {
        throw new RuntimeException('No se pudo guardar la imagen.');
    }
    chmod($destination, 0640);

    return 'uploads/' . ($subdirectory === '' ? '' : $subdirectory . '/') . $filename;
}
?>
