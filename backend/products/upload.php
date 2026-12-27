<?php
require_once __DIR__ . '/../auth/db.php';
require_once __DIR__ . '/../auth/security.php';

api_method(['POST']);
api_require_user($conn, 'vendedor');

try {
    if (!isset($_FILES['imagen'])) {
        api_json(400, ['success' => false, 'message' => 'Debes adjuntar una imagen.']);
    }
    $imagePath = api_save_image_upload($_FILES['imagen'], 'products');
    api_json(201, ['success' => true, 'imagen' => $imagePath]);
} catch (InvalidArgumentException $exception) {
    api_json(400, ['success' => false, 'message' => $exception->getMessage()]);
} catch (RuntimeException $exception) {
    api_log_failure('product_image_storage', $exception);
    api_error();
} catch (Random\RandomException $exception) {
    api_log_failure('product_image_name', $exception);
    api_error();
}
?>
