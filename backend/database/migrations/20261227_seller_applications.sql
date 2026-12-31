CREATE TABLE IF NOT EXISTS seller_applications (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    workshop_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL,
    crafts TEXT NOT NULL,
    status ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    review_note VARCHAR(500) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at DATETIME NULL,
    pending_user_id INT GENERATED ALWAYS AS (
        CASE WHEN status = 'pending' THEN user_id ELSE NULL END
    ) STORED,
    UNIQUE KEY uq_seller_applications_pending_user (pending_user_id),
    INDEX idx_seller_applications_status_created (status, created_at),
    CONSTRAINT fk_seller_applications_user
        FOREIGN KEY (user_id) REFERENCES usuarios(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
