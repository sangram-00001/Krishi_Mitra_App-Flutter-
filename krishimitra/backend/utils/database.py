"""
Database initialization and connection utility.
"""
import os
import mysql.connector
from mysql.connector import Error


def get_connection():
    """Get a MySQL database connection."""
    return mysql.connector.connect(
        host=os.getenv('MYSQL_HOST', 'localhost'),
        user=os.getenv('MYSQL_USER', 'root'),
        password=os.getenv('MYSQL_PASSWORD', '12345678'),
        database=os.getenv('MYSQL_DB', 'krishimitra_db')
    )


def init_db():
    """Create all required database tables and seed admin user."""
    try:
        conn = mysql.connector.connect(
            host=os.getenv('MYSQL_HOST', 'localhost'),
            user=os.getenv('MYSQL_USER', 'root'),
            password=os.getenv('MYSQL_PASSWORD', '12345678')
        )
        cursor = conn.cursor()

        # Create database
        cursor.execute("CREATE DATABASE IF NOT EXISTS krishimitra_db")
        cursor.execute("USE krishimitra_db")

        # Users table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id INT AUTO_INCREMENT PRIMARY KEY,
                name VARCHAR(100) NOT NULL,
                email VARCHAR(150) UNIQUE NOT NULL,
                password_hash VARCHAR(255) NOT NULL,
                role ENUM('farmer', 'admin') DEFAULT 'farmer',
                location VARCHAR(200),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                is_active BOOLEAN DEFAULT TRUE
            )
        """)

        # Disease solutions table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS disease_solutions (
                id INT AUTO_INCREMENT PRIMARY KEY,
                disease_name VARCHAR(200) UNIQUE NOT NULL,
                treatment TEXT,
                prevention TEXT,
                pesticides TEXT,
                description TEXT,
                severity ENUM('low', 'medium', 'high') DEFAULT 'medium',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        # Crop predictions log table
        cursor.execute("""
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
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
            )
        """)

        # Disease scan logs
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS disease_scans (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id INT,
                image_path VARCHAR(500),
                detected_disease VARCHAR(200),
                confidence FLOAT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
            )
        """)

        # Chat logs
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS chat_logs (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id INT,
                message TEXT,
                response TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
            )
        """)

        conn.commit()
        print("✅ Database tables created successfully")

        # Seed admin user
        _seed_admin(cursor, conn)

        # Seed disease solutions
        _seed_disease_solutions(cursor, conn)

        cursor.close()
        conn.close()

    except Error as e:
        print(f"❌ Database initialization error: {e}")


def _seed_admin(cursor, conn):
    """Create default admin user if not exists."""
    import bcrypt
    cursor.execute("USE krishimitra_db")
    cursor.execute("SELECT id FROM users WHERE role='admin' LIMIT 1")
    admin = cursor.fetchone()
    if not admin:
        password_hash = bcrypt.hashpw(b'admin123', bcrypt.gensalt()).decode('utf-8')
        cursor.execute("""
            INSERT INTO users (name, email, password_hash, role, location)
            VALUES (%s, %s, %s, %s, %s)
        """, ('Admin', 'admin@krishimitra.com', password_hash, 'admin', 'HQ'))
        conn.commit()
        print("✅ Default admin user created: admin@krishimitra.com / admin123")
    else:
        print("ℹ️ Admin user already exists")


def _seed_disease_solutions(cursor, conn):
    """Seed common plant disease solutions."""
    cursor.execute("USE krishimitra_db")
    cursor.execute("SELECT COUNT(*) FROM disease_solutions")
    count = cursor.fetchone()[0]
    if count == 0:
        diseases = [
            ('Tomato Late Blight',
             'Apply copper-based fungicides. Remove and destroy infected plant parts. Ensure good drainage.',
             'Use resistant varieties. Avoid overhead irrigation. Maintain proper plant spacing.',
             'Mancozeb, Chlorothalonil, Copper hydroxide',
             'Fungal disease caused by Phytophthora infestans affecting leaves and fruits', 'high'),
            ('Tomato Early Blight',
             'Apply fungicide sprays. Remove infected lower leaves. Use mulch to prevent soil splash.',
             'Practice crop rotation. Use disease-free seeds. Avoid wetting foliage.',
             'Chlorothalonil, Mancozeb, Azoxystrobin',
             'Fungal disease caused by Alternaria solani', 'medium'),
            ('Corn Common Rust',
             'Apply fungicides when rust first appears. Remove heavily infected leaves.',
             'Plant resistant hybrids. Ensure good air circulation. Avoid late planting.',
             'Propiconazole, Azoxystrobin, Trifloxystrobin',
             'Fungal disease caused by Puccinia sorghi', 'medium'),
            ('Potato Late Blight',
             'Apply preventive fungicide sprays. Destroy infected plants immediately.',
             'Use certified disease-free seed. Plant in well-drained soil. Use resistant varieties.',
             'Metalaxyl, Chlorothalonil, Cymoxanil',
             'Devastating fungal disease caused by Phytophthora infestans', 'high'),
            ('Apple Scab',
             'Apply fungicides from green tip through petal fall. Prune infected branches.',
             'Rake and destroy fallen leaves. Prune for good air circulation.',
             'Captan, Myclobutanil, Dodine',
             'Fungal disease caused by Venturia inaequalis', 'medium'),
            ('Rice Blast',
             'Apply tricyclazole or other specific fungicides. Drain fields periodically.',
             'Use resistant varieties. Balanced fertilization. Avoid excessive nitrogen.',
             'Tricyclazole, Isoprothiolane, Carbendazim',
             'Serious fungal disease affecting rice leaves, nodes and panicles', 'high'),
            ('Tomato Healthy',
             'No treatment required. Continue regular care.',
             'Maintain good agricultural practices for continued health.',
             'No pesticides required',
             'Plant appears healthy with no signs of disease', 'low'),
        ]
        cursor.executemany("""
            INSERT INTO disease_solutions 
            (disease_name, treatment, prevention, pesticides, description, severity)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, diseases)
        conn.commit()
        print("✅ Disease solutions seeded")
