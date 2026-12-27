<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['GET', 'POST']);
$seller = api_require_user($conn, 'vendedor');

try {
    $stmt = $conn->prepare(
        'SELECT id, nombre, descripcion, precio, stock, imagen, vendedor_id, fecha_creacion
         FROM productos
         WHERE vendedor_id = :vendedor_id
         ORDER BY fecha_creacion DESC'
    );
    $stmt->execute(['vendedor_id' => $seller['id']]);
    api_json(200, ['success' => true, 'productos' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
} catch (PDOException $exception) {
    api_log_failure('seller_product_list', $exception);
    api_error();
}
?>
