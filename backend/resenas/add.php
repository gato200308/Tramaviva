<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$data = api_input();
$productId = filter_var($data['producto_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
$rating = filter_var($data['calificacion'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 5]]);
$comment = $data['comentario'] ?? '';

if ($productId === false || $rating === false || !is_string($comment) || strlen($comment) > 2000) {
    api_json(400, ['success' => false, 'message' => 'Datos de reseña inválidos.']);
}

try {
    $stmt = $conn->prepare(
        'INSERT INTO resenas (producto_id, usuario_id, calificacion, comentario)
         VALUES (:producto_id, :usuario_id, :calificacion, :comentario)'
    );
    $stmt->execute([
        'producto_id' => $productId,
        'usuario_id' => $user['id'],
        'calificacion' => $rating,
        'comentario' => trim($comment),
    ]);
    api_json(201, ['success' => true, 'message' => 'Reseña agregada.']);
} catch (PDOException $exception) {
    api_log_failure('review_create', $exception);
    api_error();
}
?>
