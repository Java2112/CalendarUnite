-- ====================================================================
-- Script de inicialización de la Base de Datos para CalendarUnite
-- Entorno: PostgreSQL en máquina virtual Ubuntu (192.168.56.10)
-- ====================================================================

-- 1. Tabla de Usuarios del sistema (Admin, Bienestar, Lider)
CREATE TABLE IF NOT EXISTS "user" (
    id_user SERIAL PRIMARY KEY,
    name_user VARCHAR(100) NOT NULL,
    subname VARCHAR(100),
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    status BOOLEAN DEFAULT TRUE,
    phone_number VARCHAR(30),
    role VARCHAR(50) DEFAULT 'Lider'
);

-- 2. Tabla de Sitios y Espacios Universitarios
CREATE TABLE IF NOT EXISTS site (
    id_site SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    address VARCHAR(200),
    building VARCHAR(100),
    classroom VARCHAR(100)
);

-- 3. Tabla de Eventos y Actividades del Cronograma
CREATE TABLE IF NOT EXISTS event (
    id_event SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    modality VARCHAR(50) NOT NULL,
    link_virtual TEXT[] DEFAULT '{}',
    description TEXT,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    start_hour TIME NOT NULL,
    end_hour TIME NOT NULL,
    status VARCHAR(50) DEFAULT 'Activo',
    id_site INT REFERENCES site(id_site) ON DELETE SET NULL,
    id_in_charge INT REFERENCES "user"(id_user) ON DELETE SET NULL
);

-- 4. Tabla de Archivos Adjuntos
CREATE TABLE IF NOT EXISTS attached_file (
    id_attached SERIAL PRIMARY KEY,
    id_user INT REFERENCES "user"(id_user) ON DELETE CASCADE,
    name VARCHAR(200),
    type VARCHAR(50),
    url TEXT,
    size VARCHAR(50)
);

-- 5. Tabla de Citas de Psicología y Acompañamiento
CREATE TABLE IF NOT EXISTS psychologist_meeting (
    id SERIAL PRIMARY KEY,
    student_name VARCHAR(120) NOT NULL,
    student_email VARCHAR(120) NOT NULL,
    student_phone VARCHAR(30),
    student_program VARCHAR(150),
    reason TEXT NOT NULL,
    date DATE NOT NULL,
    start_hour VARCHAR(10) NOT NULL,
    end_hour VARCHAR(10) NOT NULL,
    modality VARCHAR(30) DEFAULT 'Presencial',
    professional_name VARCHAR(120) NOT NULL,
    link_meeting TEXT DEFAULT '',
    status VARCHAR(30) DEFAULT 'Pendiente',
    observations TEXT DEFAULT '',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. Índices para optimizar consultas frecuentes
CREATE INDEX IF NOT EXISTS idx_user_email ON "user"(email);
CREATE INDEX IF NOT EXISTS idx_user_role ON "user"(role);
CREATE INDEX IF NOT EXISTS idx_event_dates ON event(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_psychology_status ON psychologist_meeting(status);

-- 7. Datos iniciales (semillas) si la tabla user está vacía
INSERT INTO "user" (name_user, subname, email, password_hash, status, phone_number, role)
VALUES 
    ('Carlos', 'Mendoza', 'admin@unite.edu.co', '$2b$10$wTfqTkg0dJc6u4f7x7WfseJ3N3gZ/6c1pG7kU67eYy8m1a1Uj5O1q', true, '3001234567', 'Admin'),
    ('María Elena', 'Restrepo', 'bienestar@unite.edu.co', '$2b$10$wTfqTkg0dJc6u4f7x7WfseJ3N3gZ/6c1pG7kU67eYy8m1a1Uj5O1q', true, '3109876543', 'Bienestar'),
    ('Juan Pablo', 'Ríos', 'lider@unite.edu.co', '$2b$10$wTfqTkg0dJc6u4f7x7WfseJ3N3gZ/6c1pG7kU67eYy8m1a1Uj5O1q', true, '3205557890', 'Lider')
ON CONFLICT (email) DO NOTHING;

-- 8. Sitios iniciales
INSERT INTO site (name, address, building, classroom)
VALUES 
    ('Auditorio Principal', 'Campus Principal Cra 15 # 45-20', 'Edificio A - Fundadores', 'Auditorio 1'),
    ('Salón de Cultura y Expresión Artística', 'Campus Principal Cra 15 # 45-20', 'Casa U Bienestar', 'Salón 201'),
    ('Canchas Sintéticas Múltiples', 'Campus Norte - Sector Deportivo', 'Complejo Deportivo', 'Cancha Principal'),
    ('Taller de Artes B-204', 'Campus Principal Cra 15 # 45-20', 'Edificio B - Artes Integradas', 'Taller 204'),
    ('Espacio Virtual Institucional', 'Plataforma Digital', 'Campus Virtual', 'Sala Digital')
ON CONFLICT DO NOTHING;
