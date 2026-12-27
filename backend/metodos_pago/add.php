<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$data = api_input();
$allowedFields = ['tipo', 'alias', 'marca', 'ultimos_cuatro'];
if (array_diff(array_keys($data), $allowedFields) !== []) {
    api_json(400, ['success' => false, 'message' => 'Envía solo datos de pago permitidos; nunca PAN ni CVV.']);
}

$type = $data['tipo'] ?? null;
$alias = $data['alias'] ?? '';
$brand = $data['marca'] ?? '';
$lastFour = $data['ultimos_cuatro'] ?? '';
$allowedTypes = ['tarjeta', 'paypal', 'transferencia', 'contraentrega'];
$allowedBrands = ['visa', 'mastercard', 'amex', 'discover', 'otra'];

if (is_string($brand)) {
    $brand = strtolower(trim($brand));
}
$aliasDigits = is_string($alias) ? preg_replace('/\D/', '', $alias) : '';

if (!is_string($type) || !in_array($type, $allowedTypes, true)
    || !is_string($alias) || strlen($alias) > 80
    || strlen($aliasDigits) >= 12
    || preg_match('/\b(cvv|cvc|security[\s_-]*code)\b/i', $alias) === 1
    || !is_string($brand) || ($brand !== '' && !in_array($brand, $allowedBrands, true))
    || !is_string($lastFour) || ($lastFour !== '' && preg_match('/^\d{4}$/', $lastFour) !== 1)
    || ($type === 'tarjeta' && ($brand === '' || $lastFour === ''))) {
    api_json(400, ['success' => false, 'message' => 'Datos de pago inválidos. No envíes número de tarjeta ni CVV.']);
}

$safeDetails = json_encode([
    'alias' => $alias === '' ? null : trim($alias),
    'marca' => $brand === '' ? null : $brand,
    'ultimos_cuatro' => $lastFour === '' ? null : $lastFour,
], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

try {
    $stmt = $conn->prepare(
        'INSERT INTO metodos_pago (usuario_id, tipo, detalles)
         VALUES (:usuario_id, :tipo, :detalles)'
    );
    $stmt->execute([
        'usuario_id' => $user['id'],
        'tipo' => $type,
        'detalles' => $safeDetails,
    ]);
    api_json(201, ['success' => true, 'message' => 'Método de pago agregado.']);
} catch (PDOException $exception) {
    api_log_failure('payment_method_add', $exception);
    api_error();
}
?>
