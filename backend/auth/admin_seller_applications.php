<?php
require_once __DIR__ . '/db.php';
require_once __DIR__ . '/security.php';

$admin = api_require_user($conn, 'admin');
api_method(['GET', 'POST']);

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
    $stmt = $conn->query(
        'SELECT a.id, a.workshop_name, a.city, a.crafts, a.status, a.review_note,
                a.created_at, a.reviewed_at, a.reviewed_by,
                applicant.nombre AS applicant_name,
                applicant.correo AS applicant_email,
                reviewer.nombre AS reviewer_name,
                reviewer.correo AS reviewer_email
         FROM seller_applications a
         INNER JOIN usuarios applicant ON applicant.id = a.user_id
         LEFT JOIN usuarios reviewer ON reviewer.id = a.reviewed_by
         ORDER BY (a.status = \'pending\') DESC, a.created_at DESC, a.id DESC'
    );
    api_json(200, ['success' => true, 'solicitudes' => $stmt->fetchAll(PDO::FETCH_ASSOC)]);
}

$data = api_input();
$applicationId = filter_var(
    $data['id'] ?? null,
    FILTER_VALIDATE_INT,
    ['options' => ['min_range' => 1]]
);
$action = $data['accion'] ?? null;
$reviewNote = $data['motivo'] ?? null;
if ($applicationId === false
    || !in_array($action, ['approve', 'reject'], true)
    || !is_string($reviewNote)
    || trim($reviewNote) === ''
    || strlen(trim($reviewNote)) > 500) {
    api_json(400, ['success' => false, 'message' => 'Identificador, acción y motivo válidos son requeridos.']);
}
$reviewNote = trim($reviewNote);

try {
    $conn->beginTransaction();
    $stmt = $conn->prepare(
        'SELECT id, user_id, status
         FROM seller_applications
         WHERE id = :id
         FOR UPDATE'
    );
    $stmt->execute(['id' => $applicationId]);
    $application = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$application) {
        $conn->rollBack();
        api_json(404, ['success' => false, 'message' => 'Solicitud no encontrada.']);
    }
    if ($application['status'] !== 'pending') {
        $conn->rollBack();
        api_json(409, ['success' => false, 'message' => 'La solicitud ya fue revisada.']);
    }

    $stmt = $conn->prepare('SELECT rol FROM usuarios WHERE id = :id FOR UPDATE');
    $stmt->execute(['id' => $application['user_id']]);
    $applicantRole = $stmt->fetchColumn();

    if ($action === 'approve') {
        if ($applicantRole !== 'usuario') {
            $conn->rollBack();
            api_json(409, ['success' => false, 'message' => 'La cuenta ya no puede ser aprobada como vendedora.']);
        }
        $stmt = $conn->prepare(
            "UPDATE usuarios SET rol = 'vendedor' WHERE id = :id AND rol = 'usuario'"
        );
        $stmt->execute(['id' => $application['user_id']]);
        if ($stmt->rowCount() !== 1) {
            $conn->rollBack();
            api_json(409, ['success' => false, 'message' => 'No se pudo actualizar el rol de la cuenta.']);
        }
    }

    $status = $action === 'approve' ? 'approved' : 'rejected';
    $stmt = $conn->prepare(
        'UPDATE seller_applications
         SET status = :status, review_note = :review_note,
             reviewed_at = UTC_TIMESTAMP(), reviewed_by = :reviewed_by
         WHERE id = :id AND status = \'pending\''
    );
    $stmt->execute([
        'status' => $status,
        'review_note' => $reviewNote,
        'reviewed_by' => $admin['id'],
        'id' => $applicationId,
    ]);
    if ($stmt->rowCount() !== 1) {
        $conn->rollBack();
        api_json(409, ['success' => false, 'message' => 'La solicitud ya fue revisada.']);
    }
    $conn->commit();

    api_json(200, ['success' => true, 'message' => 'Solicitud revisada.']);
} catch (PDOException $exception) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    api_log_failure('admin_seller_application_review', $exception);
    api_error();
}
?>
