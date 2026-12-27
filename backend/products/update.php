<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST', 'PUT']);
$seller = api_require_user($conn, 'vendedor');
$data = api_input();
$productId = api_require_id($data['id'] ?? $_GET['id'] ?? null);
$product = api_product_fields($data);

try {
    api_require_product_owner($conn, $productId, $seller['id']);
    $imagePath = null;
    if (isset($_FILES['imagen'])) {
        $imagePath = api_save_image_upload($_FILES['imagen'], 'products');
    } elseif (isset($data['imagen_base64'])) {
        if (!is_string($data['imagen_base64'])) {
            api_json(400, ['success' => false, 'message' => 'Imagen inválida.']);
        }
        $imagePath = api_save_base64_image($data['imagen_base64'], 'products');
    }

    $sql = 'UPDATE productos
            SET nombre = :nombre,
                descripcion = :descripcion,
                precio = :precio,
                stock = :stock';
    $parameters = [...$product, 'id' => $productId, 'vendedor_id' => $seller['id']];
    if ($imagePath !== null) {
        $sql .= ', imagen = :imagen';
        $parameters['imagen'] = $imagePath;
    }
    $sql .= ' WHERE id = :id AND vendedor_id = :vendedor_id';

    $stmt = $conn->prepare($sql);
    $stmt->execute($parameters);
    api_json(200, ['success' => true, 'message' => 'Producto actualizado correctamente.']);
} catch (InvalidArgumentException $exception) {
    api_json(400, ['success' => false, 'message' => $exception->getMessage()]);
} catch (PDOException $exception) {
    api_log_failure('product_update', $exception);
    api_error();
} catch (RuntimeException $exception) {
    api_log_failure('product_image_storage', $exception);
    api_error();
} catch (Random\RandomException $exception) {
    api_log_failure('product_image_name', $exception);
    api_error();
}
?>
