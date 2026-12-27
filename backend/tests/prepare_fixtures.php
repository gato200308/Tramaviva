<?php
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../auth/db.php';

$email = 'test-vendedor@tramaviva.local';
$passwordHash = password_hash('tramaviva-test-2026', PASSWORD_DEFAULT);
$stmt = $conn->prepare(
    "INSERT INTO usuarios (nombre, correo, contrasena, rol, direccion, telefono)
     VALUES ('Vendedor de pruebas', :correo, :contrasena, 'vendedor', 'Dirección ficticia', '3000000001')
     ON DUPLICATE KEY UPDATE
        nombre = VALUES(nombre),
        contrasena = VALUES(contrasena),
        rol = 'vendedor'"
);
$stmt->execute(['correo' => $email, 'contrasena' => $passwordHash]);

$stmt = $conn->prepare('SELECT id FROM usuarios WHERE correo = :correo');
$stmt->execute(['correo' => $email]);
$sellerId = (int) $stmt->fetchColumn();

$productName = 'TEST Producto de propietaria';
$stmt = $conn->prepare(
    'SELECT id FROM productos WHERE nombre = :nombre AND vendedor_id = :vendedor_id LIMIT 1'
);
$stmt->execute(['nombre' => $productName, 'vendedor_id' => $sellerId]);
if ($stmt->fetchColumn() === false) {
    $stmt = $conn->prepare(
        'INSERT INTO productos (nombre, descripcion, precio, stock, vendedor_id)
         VALUES (:nombre, :descripcion, 10.00, 1, :vendedor_id)'
    );
    $stmt->execute([
        'nombre' => $productName,
        'descripcion' => 'Registro ficticio para probar autorización entre vendedores.',
        'vendedor_id' => $sellerId,
    ]);
}

echo "Fixtures de seguridad listos.\n";
?>
