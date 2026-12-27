<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST', 'DELETE']);
$user = api_require_user($conn);
$data = api_input();
$methodId = api_require_id($data['id'] ?? $_GET['id'] ?? null);

try {
    $stmt = $conn->prepare(
        'DELETE FROM metodos_pago
         WHERE id = :id AND usuario_id = :usuario_id'
    );
    $stmt->execute(['id' => $methodId, 'usuario_id' => $user['id']]);
    api_json(200, ['success' => true, 'message' => 'Método de pago eliminado.']);
} catch (PDOException $exception) {
    api_log_failure('payment_method_delete', $exception);
    api_error();
}
?>
