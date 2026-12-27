<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$data = api_input();
$productId = api_require_id($data['producto_id'] ?? null);

try {
    $stmt = $conn->prepare(
        'SELECT id FROM favoritos
         WHERE usuario_id = :usuario_id AND producto_id = :producto_id
         LIMIT 1'
    );
    $stmt->execute(['usuario_id' => $user['id'], 'producto_id' => $productId]);
    if ($stmt->fetchColumn() === false) {
        $stmt = $conn->prepare(
            'INSERT INTO favoritos (usuario_id, producto_id)
             VALUES (:usuario_id, :producto_id)'
        );
        $stmt->execute(['usuario_id' => $user['id'], 'producto_id' => $productId]);
    }
    api_json(200, ['success' => true, 'message' => 'Agregado a favoritos.']);
} catch (PDOException $exception) {
    api_log_failure('favorite_add', $exception);
    api_error();
}
?>
