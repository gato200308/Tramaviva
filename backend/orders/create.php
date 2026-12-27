<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
$user = api_require_user($conn);
$data = api_input();
$items = $data['productos'] ?? null;
$shippingAddress = $data['direccion_envio'] ?? '';

if (!is_array($items) || $items === [] || count($items) > 50
    || !is_string($shippingAddress)) {
    api_json(400, ['success' => false, 'message' => 'Datos de pedido inválidos.']);
}
$shippingAddress = trim($shippingAddress);
if (strlen($shippingAddress) > 255) {
    api_json(400, ['success' => false, 'message' => 'Datos de pedido inválidos.']);
}

$quantities = [];
foreach ($items as $item) {
    if (!is_array($item)) {
        api_json(400, ['success' => false, 'message' => 'Datos de pedido inválidos.']);
    }
    $productId = filter_var($item['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    $quantity = filter_var($item['cantidad'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 1000]]);
    if ($productId === false || $quantity === false || isset($quantities[$productId])) {
        api_json(400, ['success' => false, 'message' => 'Datos de pedido inválidos.']);
    }
    $quantities[$productId] = $quantity;
}

try {
    $conn->beginTransaction();
    $productQuery = $conn->prepare(
        'SELECT precio FROM productos WHERE id = :id FOR UPDATE'
    );
    $products = [];
    $total = 0.0;
    foreach ($quantities as $productId => $quantity) {
        $productQuery->execute(['id' => $productId]);
        $price = $productQuery->fetchColumn();
        if ($price === false) {
            $conn->rollBack();
            api_json(400, ['success' => false, 'message' => 'Uno o más productos no están disponibles.']);
        }
        $products[] = [
            'id' => $productId,
            'cantidad' => $quantity,
            'precio' => (float) $price,
        ];
        $total += (float) $price * $quantity;
    }

    $stmt = $conn->prepare(
        'INSERT INTO pedidos (usuario_id, total, direccion_envio)
         VALUES (:usuario_id, :total, :direccion_envio)'
    );
    $stmt->execute([
        'usuario_id' => $user['id'],
        'total' => $total,
        'direccion_envio' => $shippingAddress === '' ? null : $shippingAddress,
    ]);
    $orderId = (int) $conn->lastInsertId();

    $detail = $conn->prepare(
        'INSERT INTO detalle_pedidos
            (pedido_id, producto_id, cantidad, precio_unitario)
         VALUES (:pedido_id, :producto_id, :cantidad, :precio_unitario)'
    );
    foreach ($products as $product) {
        $detail->execute([
            'pedido_id' => $orderId,
            'producto_id' => $product['id'],
            'cantidad' => $product['cantidad'],
            'precio_unitario' => $product['precio'],
        ]);
    }
    $conn->commit();

    api_json(201, ['success' => true, 'message' => 'Pedido creado correctamente.', 'id' => $orderId]);
} catch (PDOException $exception) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    api_log_failure('order_create', $exception);
    api_error();
}
?>
