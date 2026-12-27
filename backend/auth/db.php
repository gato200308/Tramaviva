<?php
if (PHP_SAPI !== 'cli') {
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');

    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
        http_response_code(200);
        exit();
    }
}

ini_set('display_errors', '0');

$envPath = dirname(__DIR__) . '/.env';
if (!is_readable($envPath)) {
    error_log('database_configuration_unavailable');
    if (PHP_SAPI === 'cli') {
        throw new PDOException('Database environment file is not readable.');
    }
    http_response_code(503);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'Servicio temporalmente no disponible.']);
    exit;
}

$database = parse_ini_file($envPath, false, INI_SCANNER_RAW);
if ($database === false) {
    error_log('database_configuration_invalid');
    if (PHP_SAPI === 'cli') {
        throw new PDOException('Database environment file is invalid.');
    }
    http_response_code(503);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'Servicio temporalmente no disponible.']);
    exit;
}

$configValue = static function (string $key, string $default = '') use ($database): string {
    $environmentValue = getenv($key);
    return $environmentValue === false
        ? (string) ($database[$key] ?? $default)
        : $environmentValue;
};

$host = $configValue('DB_HOST', '127.0.0.1');
$port = $configValue('DB_PORT', '3306');
$name = $configValue('DB_NAME');
$user = $configValue('DB_USER');
$password = $configValue('DB_PASSWORD');
$charset = $configValue('DB_CHARSET', 'utf8mb4');
$appKey = $configValue('APP_KEY');

if ($name === '' || $user === '' || $password === '' || strlen($appKey) < 32) {
    error_log('database_configuration_incomplete');
    if (PHP_SAPI === 'cli') {
        throw new PDOException('Database environment configuration is incomplete.');
    }
    http_response_code(503);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'Servicio temporalmente no disponible.']);
    exit;
}

try {
    $conn = new PDO(
        "mysql:host=$host;port=$port;dbname=$name;charset=$charset",
        $user,
        $password,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]
    );
    $conn->exec("SET time_zone = '+00:00'");
} catch (PDOException $exception) {
    error_log('database_connection_failed');
    if (PHP_SAPI === 'cli') {
        throw $exception;
    }

    http_response_code(503);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['success' => false, 'message' => 'Servicio temporalmente no disponible.']);
    exit;
}
?>
