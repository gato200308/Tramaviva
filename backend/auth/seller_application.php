<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

api_method(['GET', 'POST']);
$user = api_require_user($conn);

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
    $stmt = $conn->prepare(
        'SELECT id, workshop_name, city, crafts, status, review_note, created_at, reviewed_at
         FROM seller_applications
         WHERE user_id = :user_id
         ORDER BY id DESC
         LIMIT 1'
    );
    $stmt->execute(['user_id' => $user['id']]);
    $application = $stmt->fetch(PDO::FETCH_ASSOC);
    api_json(200, [
        'success' => true,
        'solicitud' => $application === false ? null : $application,
    ]);
}

if ($user['rol'] !== 'usuario') {
    api_json(403, ['success' => false, 'message' => 'Solo las cuentas de usuario pueden solicitar vender.']);
}

$data = api_input();
$workshopName = $data['nombre_taller'] ?? null;
$city = $data['ciudad'] ?? null;
$crafts = $data['artesanias'] ?? null;

if (!is_string($workshopName) || !is_string($city) || !is_string($crafts)) {
    api_json(400, ['success' => false, 'message' => 'Completa los datos de la solicitud.']);
}

$workshopName = trim($workshopName);
$city = trim($city);
$crafts = trim($crafts);
if ($workshopName === '' || strlen($workshopName) > 100
    || $city === '' || strlen($city) > 100
    || $crafts === '' || strlen($crafts) > 3000) {
    api_json(400, ['success' => false, 'message' => 'Los datos de la solicitud no son válidos.']);
}

try {
    $conn->beginTransaction();
    $stmt = $conn->prepare('SELECT rol FROM usuarios WHERE id = :user_id FOR UPDATE');
    $stmt->execute(['user_id' => $user['id']]);
    if ($stmt->fetchColumn() !== 'usuario') {
        $conn->rollBack();
        api_json(403, ['success' => false, 'message' => 'Solo las cuentas de usuario pueden solicitar vender.']);
    }

    $stmt = $conn->prepare(
        "SELECT id FROM seller_applications
         WHERE user_id = :user_id AND status = 'pending'
         LIMIT 1 FOR UPDATE"
    );
    $stmt->execute(['user_id' => $user['id']]);
    if ($stmt->fetchColumn() !== false) {
        $conn->rollBack();
        api_json(409, [
            'success' => false,
            'message' => 'Ya tienes una solicitud en revisión.',
        ]);
    }

    $stmt = $conn->prepare(
        'INSERT INTO seller_applications (user_id, workshop_name, city, crafts)
         VALUES (:user_id, :workshop_name, :city, :crafts)'
    );
    $stmt->execute([
        'user_id' => $user['id'],
        'workshop_name' => $workshopName,
        'city' => $city,
        'crafts' => $crafts,
    ]);
    $applicationId = (int) $conn->lastInsertId();
    $conn->commit();

    $stmt = $conn->prepare(
        'SELECT id, workshop_name, city, crafts, status, review_note, created_at, reviewed_at
         FROM seller_applications WHERE id = :id'
    );
    $stmt->execute(['id' => $applicationId]);
    api_json(201, ['success' => true, 'solicitud' => $stmt->fetch(PDO::FETCH_ASSOC)]);
} catch (PDOException $exception) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    if ($exception->getCode() === '23000') {
        api_json(409, [
            'success' => false,
            'message' => 'Ya tienes una solicitud en revisión.',
        ]);
    }
    api_log_failure('seller_application', $exception);
    api_error();
}
?>
