<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST', 'DELETE']);
$seller = api_require_user($conn, 'vendedor');
$data = api_input();
$productId = api_require_id($data['id'] ?? $_GET['id'] ?? null);

try {
    api_require_product_owner($conn, $productId, $seller['id']);
    $stmt = $conn->prepare(
        'DELETE FROM productos WHERE id = :id AND vendedor_id = :vendedor_id'
    );
    $stmt->execute(['id' => $productId, 'vendedor_id' => $seller['id']]);
    api_json(200, ['success' => true, 'message' => 'Producto eliminado correctamente.']);
} catch (PDOException $exception) {
    api_log_failure('product_delete', $exception);
    api_error();
}
?>
