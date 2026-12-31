<?php
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../auth/db.php';

$email = strtolower(trim($argv[1] ?? ''));
if ($email === '' || filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
    fwrite(STDERR, "Uso: php scripts/set_admin.php <correo>\n");
    exit(2);
}

$stmt = $conn->prepare('SELECT id, correo, rol FROM usuarios WHERE correo = :correo');
$stmt->execute(['correo' => $email]);
$user = $stmt->fetch(PDO::FETCH_ASSOC);
if (!$user) {
    fwrite(STDERR, "No existe una cuenta con ese correo.\n");
    exit(1);
}
if ($user['rol'] === 'admin') {
    fwrite(STDOUT, "La cuenta ya tiene el rol admin.\n");
    exit(0);
}

fwrite(STDOUT, "¿Asignar el rol admin a {$user['correo']}? Escribe SI: ");
if (trim((string) fgets(STDIN)) !== 'SI') {
    fwrite(STDOUT, "Sin cambios.\n");
    exit(0);
}

try {
    $conn->beginTransaction();
    $stmt = $conn->prepare('SELECT rol FROM usuarios WHERE id = :id FOR UPDATE');
    $stmt->execute(['id' => $user['id']]);
    $currentRole = $stmt->fetchColumn();
    if ($currentRole === false) {
        $conn->rollBack();
        fwrite(STDERR, "La cuenta ya no existe.\n");
        exit(1);
    }
    if ($currentRole !== 'admin') {
        $stmt = $conn->prepare('UPDATE usuarios SET rol = \'admin\' WHERE id = :id');
        $stmt->execute(['id' => $user['id']]);
        if ($stmt->rowCount() !== 1) {
            $conn->rollBack();
            fwrite(STDERR, "No se pudo asignar el rol admin.\n");
            exit(1);
        }
    }
    $conn->commit();
} catch (PDOException $exception) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    error_log('admin_role_assignment_failed type=' . get_class($exception));
    fwrite(STDERR, "No se pudo asignar el rol admin.\n");
    exit(1);
}

fwrite(STDOUT, "Rol admin asignado. Cierra la sesión e inicia sesión de nuevo.\n");
?>
