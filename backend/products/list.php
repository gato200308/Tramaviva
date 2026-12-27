<?php
header('Content-Type: application/json; charset=utf-8');
ini_set('display_errors', '0');

try {
    require_once __DIR__ . '/../auth/db.php';
    require_once __DIR__ . '/../auth/security.php';

    $stmt = $conn->prepare(
        'SELECT p.*, u.nombre AS vendedor_nombre
         FROM productos p
         JOIN usuarios u ON p.vendedor_id = u.id
         ORDER BY p.fecha_creacion DESC'
    );
    $stmt->execute();
    $productos = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo json_encode(
        ['success' => true, 'productos' => $productos],
        JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES
    );
} catch (PDOException $e) {
    error_log('products_list_failed');
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => 'No se pudieron cargar los productos.',
    ]);
}
?>
