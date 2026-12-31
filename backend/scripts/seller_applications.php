<?php
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../auth/db.php';

$usage = static function (): never {
    fwrite(
        STDERR,
        "Uso:\n"
        . "  php scripts/seller_applications.php list [pending|approved|rejected|all]\n"
        . "  php scripts/seller_applications.php approve <id> <admin-correo> <motivo>\n"
        . "  php scripts/seller_applications.php reject <id> <admin-correo> <motivo>\n"
    );
    exit(2);
};

$command = $argv[1] ?? '';
if ($command === 'list') {
    $filter = $argv[2] ?? 'pending';
    if (!in_array($filter, ['pending', 'approved', 'rejected', 'all'], true)) {
        $usage();
    }

    $sql =
        'SELECT a.id, a.status, a.workshop_name, a.city, a.crafts, a.review_note,
                a.created_at, a.reviewed_at, u.nombre, u.correo
         FROM seller_applications a
         INNER JOIN usuarios u ON u.id = a.user_id';
    if ($filter !== 'all') {
        $sql .= ' WHERE a.status = :status';
    }
    $sql .= ' ORDER BY a.created_at, a.id';
    $stmt = $conn->prepare($sql);
    if ($filter !== 'all') {
        $stmt->execute(['status' => $filter]);
    } else {
        $stmt->execute();
    }
    $applications = $stmt->fetchAll(PDO::FETCH_ASSOC);
    if ($applications === []) {
        fwrite(STDOUT, "No hay solicitudes para el filtro $filter.\n");
        exit(0);
    }

    $clean = static fn (mixed $value): string => str_replace(
        ['|', "\r", "\n", "\0"],
        ['/', ' ', ' ', ' '],
        (string) $value
    );
    foreach ($applications as $application) {
        fwrite(
            STDOUT,
            sprintf(
                "#%d | %s | %s | %s | %s | %s | %s\n",
                $application['id'],
                $application['status'],
                $clean($application['correo']),
                $clean($application['workshop_name']),
                $clean($application['city']),
                $clean($application['crafts']),
                $clean($application['created_at'])
            )
        );
        if ($application['review_note'] !== null) {
            fwrite(STDOUT, '  Revisión: ' . $clean($application['review_note']) . "\n");
        }
    }
    exit(0);
}

if (!in_array($command, ['approve', 'reject'], true)) {
    $usage();
}

$applicationId = filter_var(
    $argv[2] ?? null,
    FILTER_VALIDATE_INT,
    ['options' => ['min_range' => 1]]
);
if ($applicationId === false) {
    $usage();
}

$reviewerEmail = strtolower(trim($argv[3] ?? ''));
$reviewNote = trim($argv[4] ?? '');
if (filter_var($reviewerEmail, FILTER_VALIDATE_EMAIL) === false
    || $reviewNote === '' || strlen($reviewNote) > 500) {
    fwrite(STDERR, "Indica el correo del administrador y un motivo de hasta 500 caracteres.\n");
    exit(2);
}

if ($command === 'approve') {
    fwrite(STDOUT, "¿Aprobar la solicitud #$applicationId? Escribe SI: ");
} else {
    fwrite(STDOUT, "¿Rechazar la solicitud #$applicationId? Escribe SI: ");
}
if (trim((string) fgets(STDIN)) !== 'SI') {
    fwrite(STDOUT, "Sin cambios.\n");
    exit(0);
}

try {
    $conn->beginTransaction();
    $stmt = $conn->prepare(
        "SELECT id FROM usuarios WHERE correo = :correo AND rol = 'admin' FOR UPDATE"
    );
    $stmt->execute(['correo' => $reviewerEmail]);
    $reviewerId = $stmt->fetchColumn();
    if ($reviewerId === false) {
        $conn->rollBack();
        fwrite(STDERR, "La cuenta indicada no tiene el rol admin.\n");
        exit(1);
    }

    $stmt = $conn->prepare(
        'SELECT user_id FROM seller_applications WHERE id = :id'
    );
    $stmt->execute(['id' => $applicationId]);
    $userId = $stmt->fetchColumn();
    if ($userId === false) {
        $conn->rollBack();
        fwrite(STDERR, "La solicitud no existe.\n");
        exit(1);
    }

    $stmt = $conn->prepare('SELECT rol FROM usuarios WHERE id = :user_id FOR UPDATE');
    $stmt->execute(['user_id' => $userId]);
    $userRole = $stmt->fetchColumn();

    $stmt = $conn->prepare(
        'SELECT id, user_id, status
         FROM seller_applications
         WHERE id = :id
         FOR UPDATE'
    );
    $stmt->execute(['id' => $applicationId]);
    $application = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$application
        || (int) $application['user_id'] !== (int) $userId
        || $application['status'] !== 'pending') {
        $conn->rollBack();
        fwrite(STDERR, "La solicitud no existe o ya fue revisada.\n");
        exit(1);
    }

    if ($command === 'approve') {
        if ($userRole !== 'usuario') {
            $conn->rollBack();
            fwrite(STDERR, "La cuenta ya no es elegible; no se hicieron cambios.\n");
            exit(1);
        }

        $stmt = $conn->prepare(
            "UPDATE usuarios SET rol = 'vendedor' WHERE id = :user_id AND rol = 'usuario'"
        );
        $stmt->execute(['user_id' => $application['user_id']]);
        if ($stmt->rowCount() !== 1) {
            $conn->rollBack();
            fwrite(STDERR, "No se pudo actualizar el rol; no se hicieron cambios.\n");
            exit(1);
        }

        $stmt = $conn->prepare(
            "UPDATE seller_applications
             SET status = 'approved', review_note = :review_note,
                 reviewed_at = UTC_TIMESTAMP(), reviewed_by = :reviewed_by
             WHERE id = :id AND status = 'pending'"
        );
        $stmt->execute([
            'review_note' => $reviewNote,
            'reviewed_by' => $reviewerId,
            'id' => $applicationId,
        ]);
    } else {
        $stmt = $conn->prepare(
            "UPDATE seller_applications
             SET status = 'rejected', review_note = :review_note,
                 reviewed_at = UTC_TIMESTAMP(), reviewed_by = :reviewed_by
             WHERE id = :id AND status = 'pending'"
        );
        $stmt->execute([
            'review_note' => $reviewNote,
            'reviewed_by' => $reviewerId,
            'id' => $applicationId,
        ]);
    }

    if ($stmt->rowCount() !== 1) {
        $conn->rollBack();
        fwrite(STDERR, "No se pudo revisar la solicitud; no se hicieron cambios.\n");
        exit(1);
    }
    $conn->commit();
    fwrite(STDOUT, $command === 'approve'
        ? "Solicitud aprobada; la cuenta ahora es vendedora.\n"
        : "Solicitud rechazada; la cuenta conserva su rol.\n");
} catch (PDOException $exception) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    error_log('seller_application_review_failed type=' . get_class($exception));
    fwrite(STDERR, "No se pudo completar la revisión.\n");
    exit(1);
}
?>
