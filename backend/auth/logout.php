<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$token = api_bearer_token();

try {
    $stmt = $conn->prepare(
        'UPDATE auth_sessions
         SET revoked_at = UTC_TIMESTAMP()
         WHERE token_hash = :token_hash
           AND user_id = :user_id
           AND revoked_at IS NULL'
    );
    $stmt->execute([
        'token_hash' => hash('sha256', $token),
        'user_id' => $user['id'],
    ]);
    api_json(200, ['success' => true, 'message' => 'Sesión cerrada.']);
} catch (PDOException $exception) {
    api_log_failure('logout', $exception);
    api_error();
}
?>
