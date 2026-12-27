<?php
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

$rawPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$path = rawurldecode(is_string($rawPath) ? $rawPath : '/');
$path = str_replace('\\', '/', $path);
$segments = explode('/', trim($path, '/'));
$blockedFiles = ['vendedores_add.php', 'vendedores_update.php'];

if (str_contains($path, "\0")) {
    http_response_code(404);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'No encontrado.']);
    return true;
}

foreach ($segments as $segment) {
    $lower = strtolower($segment);
    if ($segment === '..'
        || str_starts_with($lower, '.')
        || in_array($lower, ['database', 'docs', 'scripts', 'tests'], true)
        || in_array($lower, $blockedFiles, true)) {
        http_response_code(404);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode(['success' => false, 'message' => 'No encontrado.']);
        return true;
    }
}

$root = realpath(__DIR__);
$requestedFile = realpath(__DIR__ . $path);
if ($requestedFile !== false
    && str_starts_with($requestedFile, $root . DIRECTORY_SEPARATOR)
    && is_file($requestedFile)) {
    return false;
}

require __DIR__ . '/index.php';
?>
