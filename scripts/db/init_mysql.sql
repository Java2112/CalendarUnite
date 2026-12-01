-- ====================================================================
-- Script de inicialización de la Base de Datos para CalendarUnite
-- Entorno: MariaDB / MySQL con phpMyAdmin en Ubuntu (192.168.56.10)
-- ====================================================================

CREATE DATABASE IF NOT EXISTS calendarunite CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE calendarunite;

-- 1. Tabla de Usuarios del sistema (Admin, Bienestar, Lider)
CREATE TABLE IF NOT EXISTS `user` (
    id_user INT AUTO_INCREMENT PRIMARY KEY,
    name_user VARCHAR(100) NOT NULL,
    subname VARCHAR(100),
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    status BOOLEAN DEFAULT TRUE,
    phone_number VARCHAR(30),
    role VARCHAR(50) DEFAULT 'Lider'
) ENGINE=InnoDB;

-- 2. Tabla de Sitios y Espacios Universitarios
CREATE TABLE IF NOT EXISTS site (
    id_site INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    address VARCHAR(200),
    building VARCHAR(100),
    classroom VARCHAR(100)
) ENGINE=InnoDB;

-- 3. Tabla de Eventos y Actividades del Cronograma
CREATE TABLE IF NOT EXISTS event (
    id_event INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    modality VARCHAR(50) NOT NULL,
    link_virtual TEXT,
    description TEXT,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    start_hour TIME NOT NULL,
    end_hour TIME NOT NULL,
    status VARCHAR(50) DEFAULT 'Activo',
    id_site INT,
    id_in_charge INT,
    FOREIGN KEY (id_site) REFERENCES site(id_site) ON DELETE SET NULL,
    FOREIGN KEY (id_in_charge) REFERENCES `user`(id_user) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 4. Tabla de Archivos Adjuntos
CREATE TABLE IF NOT EXISTS attached_file (
    id_attached INT AUTO_INCREMENT PRIMARY KEY,
    id_user INT,
    name VARCHAR(200),
    type VARCHAR(50),
    url TEXT,
    size VARCHAR(50),
    FOREIGN KEY (id_user) REFERENCES `user`(id_user) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 5. Tabla de Citas de Psicología y Acompañamiento
CREATE TABLE IF NOT EXISTS psychologist_meeting (
    id_registration INT AUTO_INCREMENT PRIMARY KEY,
    id INT,
    student_name VARCHAR(120) NOT NULL,
    student_email VARCHAR(120) NOT NULL,
    student_phone VARCHAR(30),
    student_program VARCHAR(150),
    student_code VARCHAR(50),
    reason TEXT NOT NULL,
    date DATE NOT NULL,
    start_hour VARCHAR(10) NOT NULL,
    end_hour VARCHAR(10) NOT NULL,
    modality VARCHAR(30) DEFAULT 'Presencial',
    professional_name VARCHAR(120) NOT NULL,
    link_meeting TEXT,
    status VARCHAR(30) DEFAULT 'Pendiente',
    observations TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 6. Cuentas iniciales de usuarios (Admin, Bienestar, Lider)
-- Contraseñas reales hasheadas con bcrypt: admin123, bienestar123, lider123
INSERT INTO `user` (name_user, subname, email, password_hash, status, phone_number, role)
VALUES 
    ('Carlos', 'Mendoza', 'admin@unite.edu.co', '$2b$10$1VbBii8X0kQVdH.nFo6Q1eM0ZZ0BvEi7XsSRBLzwf8VWhawzjRjtq', 1, '3001234567', 'Admin'),
    ('María Elena', 'Restrepo', 'bienestar@unite.edu.co', '$2b$10$LDNLLdyUxOu0WW.dj/w25.p4cLbgmHpb7HJf.pNQzzBKH.uizW/tC', 1, '3109876543', 'Bienestar'),
    ('Juan Pablo', 'Ríos', 'lider@unite.edu.co', '$2b$10$aQLPmD5UOvPIOkV4ThplH.lwpOle.mD9hhVVW3OAtkJh5VUZJcBWC', 1, '3205557890', 'Lider'),
    ('Carlos', 'Mendoza', 'admin@uniempresarial.edu.co', '$2b$10$1VbBii8X0kQVdH.nFo6Q1eM0ZZ0BvEi7XsSRBLzwf8VWhawzjRjtq', 1, '3001234567', 'Admin'),
    ('María Elena', 'Restrepo', 'bienestar@uniempresarial.edu.co', '$2b$10$LDNLLdyUxOu0WW.dj/w25.p4cLbgmHpb7HJf.pNQzzBKH.uizW/tC', 1, '3109876543', 'Bienestar'),
    ('Juan Pablo', 'Ríos', 'lider@uniempresarial.edu.co', '$2b$10$aQLPmD5UOvPIOkV4ThplH.lwpOle.mD9hhVVW3OAtkJh5VUZJcBWC', 1, '3205557890', 'Lider')
ON DUPLICATE KEY UPDATE password_hash=VALUES(password_hash), role=VALUES(role), status=VALUES(status);

-- 7. Sitios iniciales
INSERT INTO site (name, address, building, classroom)
VALUES 
    ('Auditorio Principal', 'Campus Principal Cra 15 # 45-20', 'Edificio A - Fundadores', 'Auditorio 1'),
    ('Salón de Cultura y Expresión Artística', 'Campus Principal Cra 15 # 45-20', 'Casa U Bienestar', 'Salón 201'),
    ('Canchas Sintéticas Múltiples', 'Campus Norte - Sector Deportivo', 'Complejo Deportivo', 'Cancha Principal'),
    ('Taller de Artes B-204', 'Campus Principal Cra 15 # 45-20', 'Edificio B - Artes Integradas', 'Taller 204'),
    ('Espacio Virtual Institucional', 'Plataforma Digital', 'Campus Virtual', 'Sala Digital');
