<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['POST', 'PUT']);
$user = api_require_user($conn);
$data = api_input();
$name = $data['nombre'] ?? null;
$email = $data['correo'] ?? null;
$address = $data['direccion'] ?? '';
$phone = $data['telefono'] ?? '';

if (is_string($name)) {
    $name = trim($name);
}
if (is_string($email)) {
    $email = strtolower(trim($email));
}

if (!is_string($name) || $name === '' || strlen($name) > 100
    || !is_string($email) || strlen($email) > 254 || filter_var($email, FILTER_VALIDATE_EMAIL) === false
    || !is_string($address) || !is_string($phone)
    || strlen($address) > 255 || strlen($phone) > 20
    || isset($data['foto_base64']) || (isset($data['foto']) && is_string($data['foto']))) {
    api_json(400, ['success' => false, 'message' => 'Datos de perfil inválidos. Envía la foto como archivo.']);
}

try {
    $photo = null;
    if (isset($_FILES['foto'])) {
        $photo = api_save_image_upload($_FILES['foto'], 'avatars');
    }

    $stmt = $conn->prepare(
        'UPDATE usuarios
         SET nombre = :nombre,
             correo = :correo,
             direccion = :direccion,
             telefono = :telefono,
             foto = COALESCE(:foto, foto)
         WHERE id = :id'
    );
    $stmt->execute([
        'nombre' => $name,
        'correo' => $email,
        'direccion' => $address === '' ? null : $address,
        'telefono' => $phone === '' ? null : $phone,
        'foto' => $photo,
        'id' => $user['id'],
    ]);

    $stmt = $conn->prepare(
        'SELECT id, nombre, correo, rol, direccion, telefono, foto
         FROM usuarios WHERE id = :id'
    );
    $stmt->execute(['id' => $user['id']]);
    api_json(200, ['success' => true, 'user' => $stmt->fetch(PDO::FETCH_ASSOC)]);
} catch (InvalidArgumentException $exception) {
    api_json(400, ['success' => false, 'message' => $exception->getMessage()]);
} catch (PDOException $exception) {
    if ($exception->getCode() === '23000') {
        api_json(409, ['success' => false, 'message' => 'No se pudo actualizar el perfil.']);
    }
    api_log_failure('profile_update', $exception);
    api_error();
} catch (RuntimeException $exception) {
    api_log_failure('profile_image_storage', $exception);
    api_error();
}
?>
