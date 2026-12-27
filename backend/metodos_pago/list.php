<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['GET', 'POST']);
$user = api_require_user($conn);

try {
    $stmt = $conn->prepare(
        'SELECT id, tipo, detalles, activo
         FROM metodos_pago
         WHERE usuario_id = :usuario_id
         ORDER BY id DESC'
    );
    $stmt->execute(['usuario_id' => $user['id']]);
    api_json(200, ['success' => true, 'metodos' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
} catch (PDOException $exception) {
    api_log_failure('payment_method_list', $exception);
    api_error();
}
?>
