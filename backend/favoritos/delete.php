<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST', 'DELETE']);
$user = api_require_user($conn);
$data = api_input();
$productId = api_require_id($data['producto_id'] ?? null);

try {
    $stmt = $conn->prepare(
        'DELETE FROM favoritos
         WHERE usuario_id = :usuario_id AND producto_id = :producto_id'
    );
    $stmt->execute(['usuario_id' => $user['id'], 'producto_id' => $productId]);
    api_json(200, ['success' => true, 'message' => 'Eliminado de favoritos.']);
} catch (PDOException $exception) {
    api_log_failure('favorite_delete', $exception);
    api_error();
}
?>
