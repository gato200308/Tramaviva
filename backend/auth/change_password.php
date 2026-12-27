<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$data = api_input();
$currentPassword = $data['contrasena_actual'] ?? null;
$newPassword = $data['contrasena_nueva'] ?? null;

if (!is_string($currentPassword) || !is_string($newPassword)
    || strlen($currentPassword) > 72 || strlen($newPassword) < 12
    || strlen($newPassword) > 72 || str_contains($currentPassword, "\0")
    || str_contains($newPassword, "\0")) {
    api_json(400, ['success' => false, 'message' => 'Datos de contraseña inválidos.']);
}

try {
    $stmt = $conn->prepare('SELECT contrasena FROM usuarios WHERE id = :id');
    $stmt->execute(['id' => $user['id']]);
    $passwordHash = $stmt->fetchColumn();

    if (!is_string($passwordHash) || !password_verify($currentPassword, $passwordHash)) {
        api_json(403, ['success' => false, 'message' => 'Contraseña actual incorrecta.']);
    }

    $stmt = $conn->prepare('UPDATE usuarios SET contrasena = :hash WHERE id = :id');
    $stmt->execute([
        'hash' => password_hash($newPassword, PASSWORD_DEFAULT),
        'id' => $user['id'],
    ]);

    $stmt = $conn->prepare(
        'UPDATE auth_sessions
         SET revoked_at = UTC_TIMESTAMP()
         WHERE user_id = :user_id AND revoked_at IS NULL'
    );
    $stmt->execute(['user_id' => $user['id']]);

    api_json(200, ['success' => true, 'message' => 'Contraseña actualizada. Inicia sesión de nuevo.']);
} catch (PDOException $exception) {
    api_log_failure('password_change', $exception);
    api_error();
}
?>
