<?php
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../auth/db.php';

$email = $argv[1] ?? '';
if (filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
    fwrite(STDERR, "Uso: php scripts/promote_seller.php correo@example.com\n");
    exit(2);
}

fwrite(STDOUT, "¿Convertir $email en vendedor? Escribe SI para confirmar: ");
$confirmation = trim((string) fgets(STDIN));
if ($confirmation !== 'SI') {
    fwrite(STDOUT, "Sin cambios.\n");
    exit(0);
}

try {
    $stmt = $conn->prepare(
        "UPDATE usuarios SET rol = 'vendedor' WHERE correo = :correo AND rol = 'usuario'"
    );
    $stmt->execute(['correo' => strtolower(trim($email))]);
    if ($stmt->rowCount() !== 1) {
        fwrite(STDERR, "No se encontró un usuario elegible; no se hicieron cambios.\n");
        exit(1);
    }

    fwrite(STDOUT, "Usuario convertido en vendedor.\n");
} catch (PDOException $exception) {
    error_log('seller_promotion_failed type=' . get_class($exception));
    fwrite(STDERR, "No se pudo completar la operación.\n");
    exit(1);
}
?>
