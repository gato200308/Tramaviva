<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['GET', 'POST']);
$user = api_require_user($conn);

try {
    $stmt = $conn->prepare(
        'SELECT p.*, u.nombre AS usuario_nombre
         FROM pedidos p
         INNER JOIN usuarios u ON u.id = p.usuario_id
         WHERE p.usuario_id = :usuario_id
         ORDER BY p.fecha DESC'
    );
    $stmt->execute(['usuario_id' => $user['id']]);
    api_json(200, ['success' => true, 'pedidos' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
} catch (PDOException $exception) {
    api_log_failure('order_list', $exception);
    api_error();
}
?>
