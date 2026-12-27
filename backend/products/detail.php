<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['GET']);
$productId = api_require_id($_GET['id'] ?? null);

try {
    $stmt = $conn->prepare(
        'SELECT p.id, p.nombre, p.descripcion, p.precio, p.stock, p.imagen,
                p.vendedor_id, p.fecha_creacion, u.nombre AS vendedor_nombre
         FROM productos p
         INNER JOIN usuarios u ON u.id = p.vendedor_id
         WHERE p.id = :id'
    );
    $stmt->execute(['id' => $productId]);
    $product = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$product) {
        api_json(404, ['success' => false, 'message' => 'Producto no encontrado.']);
    }
    api_json(200, ['success' => true, 'producto' => $product]);
} catch (PDOException $exception) {
    api_log_failure('product_detail', $exception);
    api_error();
}
?>
