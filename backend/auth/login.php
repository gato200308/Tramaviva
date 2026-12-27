<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['POST']);
$data = api_input();
$emailInput = $data['correo'] ?? null;
$password = $data['contrasena'] ?? null;

if (!is_string($emailInput)) {
    api_json(400, ['success' => false, 'message' => 'Correo o contraseña inválidos.']);
}
$email = strtolower(trim($emailInput));

if (strlen($email) > 254
    || filter_var($email, FILTER_VALIDATE_EMAIL) === false
    || !is_string($password)
    || strlen($password) < 1
    || strlen($password) > 72
    || str_contains($password, "\0")) {
    api_json(400, ['success' => false, 'message' => 'Correo o contraseña inválidos.']);
}

$remoteAddress = (string) ($_SERVER['REMOTE_ADDR'] ?? 'unknown');
$rateLimitKey = api_rate_limit_key($email, $remoteAddress, $appKey);

try {
    if (api_login_blocked($conn, $rateLimitKey)) {
        api_json(429, ['success' => false, 'message' => 'Demasiados intentos. Intenta más tarde.']);
    }

    $stmt = $conn->prepare(
        'SELECT id, nombre, correo, contrasena, rol, direccion, telefono, foto
         FROM usuarios
         WHERE correo = :correo
         LIMIT 1'
    );
    $stmt->execute(['correo' => $email]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    $validPassword = password_verify(
        $password,
        $user['contrasena'] ?? '$2y$12$7SJj9FbEDbE.llGf3XGtZunWOWrTbjG84lp2I5ad9QeFrA8erwSwW'
    );

    if (!$user || !$validPassword) {
        api_record_login_failure($conn, $rateLimitKey);
        if (api_login_blocked($conn, $rateLimitKey)) {
            api_json(429, ['success' => false, 'message' => 'Demasiados intentos. Intenta más tarde.']);
        }
        api_json(401, ['success' => false, 'message' => 'Correo o contraseña incorrectos.']);
    }

    api_clear_login_failures($conn, $rateLimitKey);
    $session = api_issue_session($conn, (int) $user['id'], 8);
    unset($user['contrasena']);

    api_json(200, [
        'success' => true,
        'token' => $session['token'],
        'expires_at' => $session['expires_at'],
        'user' => $user,
    ]);
} catch (PDOException $exception) {
    api_log_failure('login', $exception);
    api_error();
} catch (Random\RandomException $exception) {
    api_log_failure('session_token_generation', $exception);
    api_error();
}
?>
