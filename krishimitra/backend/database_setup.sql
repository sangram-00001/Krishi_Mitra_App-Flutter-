-- ============================================================
-- KrishiMitra AI - MySQL Database Setup Script
-- Run this script to initialize the database manually
-- OR use the auto-init feature (python app.py will run init_db())
-- ============================================================

CREATE DATABASE IF NOT EXISTS krishimitra_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE krishimitra_db;

-- ─── Users Table ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('farmer', 'admin') DEFAULT 'farmer',
    location VARCHAR(200),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    INDEX idx_email (email),
    INDEX idx_role (role)
);

-- ─── Disease Solutions Table ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS disease_solutions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    disease_name VARCHAR(200) UNIQUE NOT NULL,
    treatment TEXT,
    prevention TEXT,
    pesticides TEXT,
    description TEXT,
    severity ENUM('low', 'medium', 'high') DEFAULT 'medium',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_disease_name (disease_name)
);

-- ─── Crop Predictions Table ──────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS crop_predictions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    nitrogen FLOAT,
    phosphorus FLOAT,
    potassium FLOAT,
    ph FLOAT,
    temperature FLOAT,
    humidity FLOAT,
    rainfall FLOAT,
    predicted_crop VARCHAR(100),
    confidence FLOAT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id),
    INDEX idx_created_at (created_at)
);

-- ─── Disease Scans Table ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS disease_scans (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    image_path VARCHAR(500),
    detected_disease VARCHAR(200),
    confidence FLOAT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id)
);

-- ─── Chat Logs Table ─────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS chat_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    message TEXT,
    response TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id)
);

-- ─── Default Admin User ──────────────────────────────────────────────────────
-- Password: admin123 (bcrypt hashed)
-- CHANGE THIS PASSWORD IN PRODUCTION!
INSERT IGNORE INTO users (name, email, password_hash, role, location)
VALUES (
    'Admin',
    'admin@krishimitra.com',
    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj6o5UF3tRHa',
    'admin',
    'HQ'
);

-- ─── Sample Disease Solutions ────────────────────────────────────────────────
INSERT IGNORE INTO disease_solutions (disease_name, treatment, prevention, pesticides, description, severity) VALUES
('Tomato Late Blight', 
 'Apply copper-based fungicides immediately. Remove and destroy all infected plant parts. Improve drainage around plants.',
 'Use blight-resistant varieties. Avoid overhead irrigation. Maintain proper plant spacing for air circulation. Rotate crops every 2-3 years.',
 'Mancozeb, Chlorothalonil, Copper hydroxide, Metalaxyl',
 'Destructive fungal-like disease caused by Phytophthora infestans. Affects leaves, stems and fruits. Can destroy entire crop within days under humid conditions.',
 'high'),

('Tomato Early Blight',
 'Apply fungicide sprays at first sign. Remove infected lower leaves immediately. Apply mulch to prevent soil splash.',
 'Practice 2-year crop rotation. Use disease-free certified seeds. Avoid wetting foliage during irrigation. Remove plant debris after harvest.',
 'Chlorothalonil, Mancozeb, Azoxystrobin, Difenoconazole',
 'Fungal disease caused by Alternaria solani. Appears as dark concentric rings on older leaves.',
 'medium'),

('Corn Common Rust',
 'Apply systemic fungicides when rust first appears on lower leaves. Remove heavily infected plant material.',
 'Plant rust-resistant hybrids. Ensure good air circulation. Avoid late planting to miss peak infection periods.',
 'Propiconazole, Azoxystrobin, Trifloxystrobin, Tebuconazole',
 'Fungal disease caused by Puccinia sorghi. Appears as small orange-brown pustules on leaf surfaces.',
 'medium'),

('Potato Late Blight',
 'Apply preventive fungicide sprays every 7-10 days during wet weather. Destroy infected plants immediately. Harvest before disease spreads.',
 'Use certified disease-free seed potatoes. Plant in well-drained soil. Use resistant varieties. Avoid overhead irrigation.',
 'Metalaxyl, Chlorothalonil, Cymoxanil, Mancozeb + Metalaxyl',
 'Historically devastating disease caused by Phytophthora infestans. Responsible for the Irish Potato Famine.',
 'high'),

('Apple Scab',
 'Apply fungicides from green tip stage through petal fall period. Prune infected branches. Remove and destroy fallen leaves.',
 'Rake and destroy all fallen leaves. Prune trees for good air circulation. Plant scab-resistant varieties.',
 'Captan, Myclobutanil, Dodine, Trifloxystrobin',
 'Fungal disease caused by Venturia inaequalis. Causes dark scab-like lesions on leaves and fruits.',
 'medium'),

('Rice Blast',
 'Apply tricyclazole or isoprothiolane at boot leaf stage. Drain fields periodically. Avoid excessive nitrogen fertilization.',
 'Use blast-resistant varieties. Balanced fertilization - avoid excess nitrogen. Ensure proper water management.',
 'Tricyclazole, Isoprothiolane, Carbendazim, Propiconazole',
 'Most serious fungal disease of rice. Affects leaves, nodes and panicles at all growth stages.',
 'high'),

('Tomato Healthy',
 'No treatment required. Continue regular monitoring and care.',
 'Maintain good agricultural practices. Regular monitoring. Proper nutrition and irrigation.',
 'No pesticides required',
 'Plant appears healthy with no visible disease symptoms.',
 'low');

-- ─── Verification ────────────────────────────────────────────────────────────
SELECT 'Database setup complete!' as Status;
SELECT COUNT(*) as 'Total Disease Solutions' FROM disease_solutions;
SELECT COUNT(*) as 'Total Users' FROM users;
