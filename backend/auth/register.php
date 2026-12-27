<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['POST']);
$data = api_input();
$name = $data['nombre'] ?? null;
$email = $data['correo'] ?? null;
$password = $data['contrasena'] ?? null;
$address = $data['direccion'] ?? '';
$phone = $data['telefono'] ?? '';

if (!is_string($name) || !is_string($email) || !is_string($address) || !is_string($phone)) {
    api_json(400, ['success' => false, 'message' => 'Datos de registro inválidos.']);
}
$name = trim($name);
$email = strtolower(trim($email));
$address = trim($address);
$phone = trim($phone);

if ($name === '' || strlen($name) > 100
    || strlen($email) > 254 || filter_var($email, FILTER_VALIDATE_EMAIL) === false
    || !is_string($password) || strlen($password) < 12 || strlen($password) > 72
    || str_contains($password, "\0")
    || strlen($address) > 255 || strlen($phone) > 20) {
    api_json(400, ['success' => false, 'message' => 'Datos de registro inválidos.']);
}

try {
    $stmt = $conn->prepare(
        'INSERT INTO usuarios (nombre, correo, contrasena, rol, direccion, telefono)
         VALUES (:nombre, :correo, :contrasena, :rol, :direccion, :telefono)'
    );
    $stmt->execute([
        'nombre' => $name,
        'correo' => $email,
        'contrasena' => password_hash($password, PASSWORD_DEFAULT),
        'rol' => 'usuario',
        'direccion' => $address === '' ? null : $address,
        'telefono' => $phone === '' ? null : $phone,
    ]);

    api_json(201, ['success' => true, 'message' => 'Usuario registrado correctamente.']);
} catch (PDOException $exception) {
    if ($exception->getCode() === '23000') {
        api_json(409, ['success' => false, 'message' => 'No se pudo completar el registro.']);
    }
    api_log_failure('registration', $exception);
    api_error();
}
?>
