"""
KrishiMitra AI - Flask Backend
================================
Main application entry point.
"""

import os
from flask import Flask
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from dotenv import load_dotenv

from routes.auth_routes import auth_bp
from routes.crop_routes import crop_bp
from routes.disease_routes import disease_bp
from routes.weather_routes import weather_bp
from routes.chatbot_routes import chatbot_bp
from routes.admin_routes import admin_bp
from utils.database import init_db

load_dotenv()


def create_app():
    app = Flask(__name__)

    # Enable CORS
    CORS(app, resources={r"/api/*": {"origins": "*"}})

    # =========================
    # Configuration
    # =========================
    app.config["JWT_SECRET_KEY"] = os.getenv(
        "JWT_SECRET_KEY", "krishimitra-super-secret-2024"
    )
    app.config["JWT_ACCESS_TOKEN_EXPIRES"] = False

    # MySQL
    app.config["MYSQL_HOST"] = os.getenv("MYSQL_HOST", "localhost")
    app.config["MYSQL_USER"] = os.getenv("MYSQL_USER", "root")
    app.config["MYSQL_PASSWORD"] = os.getenv("MYSQL_PASSWORD", "")
    app.config["MYSQL_DB"] = os.getenv("MYSQL_DB", "krishimitra_db")

    # File uploads
    app.config["UPLOAD_FOLDER"] = "uploads"
    app.config["MAX_CONTENT_LENGTH"] = 16 * 1024 * 1024

    os.makedirs(app.config["UPLOAD_FOLDER"], exist_ok=True)

    # =========================
    # Init extensions
    # =========================
    JWTManager(app)

    # =========================
    # Register blueprints
    # =========================
    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(crop_bp, url_prefix="/api/crop")
    app.register_blueprint(disease_bp, url_prefix="/api/disease")
    app.register_blueprint(weather_bp, url_prefix="/api/weather")
    app.register_blueprint(chatbot_bp, url_prefix="/api/chatbot")
    app.register_blueprint(admin_bp, url_prefix="/api/admin")

    # =========================
    # Health check
    # =========================
    @app.route("/api/health")
    def health():
        return {"status": "ok", "message": "KrishiMitra AI Backend is running"}

    return app


# =========================
# Load ML models
# =========================
def load_models():
    """Load and cache ML models at server startup."""
    from utils.ml_loader import load_crop_model, load_disease_model

    load_crop_model()
    load_disease_model()

    print("✅ ML models loaded successfully")


# =========================
# Run server
# =========================
if __name__ == "__main__":
    app = create_app()

    with app.app_context():
        init_db()
        load_models()

    app.run(host="0.0.0.0", port=5000, debug=True)