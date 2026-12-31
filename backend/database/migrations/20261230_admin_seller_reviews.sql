ALTER TABLE usuarios
    MODIFY COLUMN rol ENUM('usuario', 'vendedor', 'admin') NOT NULL;

ALTER TABLE seller_applications
    ADD COLUMN IF NOT EXISTS reviewed_by INT NULL AFTER reviewed_at,
    ADD INDEX IF NOT EXISTS idx_seller_applications_reviewed_by (reviewed_by);
