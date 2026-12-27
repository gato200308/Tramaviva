<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['GET', 'POST']);
$user = api_require_user($conn);

try {
    $stmt = $conn->prepare(
        'SELECT e.*, p.id AS pedido_id, p.estado AS estado_pedido
         FROM envios e
         INNER JOIN pedidos p ON p.id = e.pedido_id
         WHERE p.usuario_id = :usuario_id
         ORDER BY e.id DESC'
    );
    $stmt->execute(['usuario_id' => $user['id']]);
    api_json(200, ['success' => true, 'envios' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
} catch (PDOException $exception) {
    api_log_failure('shipping_list', $exception);
    api_error();
}
?>
