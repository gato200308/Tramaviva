<?php
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

fwrite(
    STDERR,
    "La promoción directa fue deshabilitada. Revisa solicitudes pendientes con "
    . "scripts/seller_applications.php.\n"
);
exit(2);
?>
