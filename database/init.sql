CREATE TABLE IF NOT EXISTS usuarios (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    rol VARCHAR(50) NOT NULL,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO usuarios (nombre, email, rol) VALUES
('Juan Pérez', 'juan.perez@example.com', 'Administrador'),
('María García', 'maria.garcia@example.com', 'Usuario'),
('Carlos López', 'carlos.lopez@example.com', 'Editor');
