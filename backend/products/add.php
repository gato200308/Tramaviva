<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
$seller = api_require_user($conn, 'vendedor');
$data = api_input();
$product = api_product_fields($data);

try {
    $imagePath = null;
    if (isset($_FILES['imagen'])) {
        $imagePath = api_save_image_upload($_FILES['imagen'], 'products');
    } elseif (isset($data['imagen_base64'])) {
        if (!is_string($data['imagen_base64'])) {
            api_json(400, ['success' => false, 'message' => 'Imagen inválida.']);
        }
        $imagePath = api_save_base64_image($data['imagen_base64'], 'products');
    }

    $stmt = $conn->prepare(
        'INSERT INTO productos (nombre, descripcion, precio, stock, imagen, vendedor_id)
         VALUES (:nombre, :descripcion, :precio, :stock, :imagen, :vendedor_id)'
    );
    $stmt->execute([
        ...$product,
        'imagen' => $imagePath,
        'vendedor_id' => $seller['id'],
    ]);

    api_json(201, [
        'success' => true,
        'message' => 'Producto agregado correctamente.',
        'id' => (int) $conn->lastInsertId(),
        'imagen' => $imagePath,
    ]);
} catch (InvalidArgumentException $exception) {
    api_json(400, ['success' => false, 'message' => $exception->getMessage()]);
} catch (PDOException $exception) {
    api_log_failure('product_create', $exception);
    api_error();
} catch (RuntimeException $exception) {
    api_log_failure('product_image_storage', $exception);
    api_error();
} catch (Random\RandomException $exception) {
    api_log_failure('product_image_name', $exception);
    api_error();
}
?>
