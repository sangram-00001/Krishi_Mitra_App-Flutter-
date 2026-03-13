"""
Authentication routes: register, login, profile.
"""

from flask import Blueprint, request, jsonify
from flask_jwt_extended import create_access_token, jwt_required, get_jwt_identity
import bcrypt
from utils.database import get_connection

auth_bp = Blueprint("auth", __name__, url_prefix="/auth")


# =========================
# REGISTER
# =========================
@auth_bp.route("/register", methods=["POST"])
def register():
    try:
        data = request.get_json(silent=True) or {}

        name = data.get("name", "").strip()
        email = data.get("email", "").strip().lower()
        password = data.get("password", "")
        location = data.get("location", "").strip()

        if not name or not email or not password:
            return jsonify({"message": "Name, email and password are required"}), 400

        if len(password) < 6:
            return jsonify({"message": "Password must be at least 6 characters"}), 400

        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        # check if user already exists
        cursor.execute("SELECT id FROM users WHERE email=%s", (email,))
        if cursor.fetchone():
            cursor.close()
            conn.close()
            return jsonify({"message": "Email already registered"}), 409

        password_hash = bcrypt.hashpw(
            password.encode("utf-8"), bcrypt.gensalt()
        ).decode("utf-8")

        cursor.execute(
            """
            INSERT INTO users (name,email,password_hash,role,location)
            VALUES (%s,%s,%s,'farmer',%s)
            """,
            (name, email, password_hash, location),
        )

        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"message": "Registration successful"}), 201

    except Exception as e:
        return jsonify({"message": f"Server error: {str(e)}"}), 500


# =========================
# LOGIN
# =========================
@auth_bp.route("/login", methods=["POST"])
def login():
    try:
        data = request.get_json(silent=True) or {}

        email = data.get("email", "").strip().lower()
        password = data.get("password", "")

        if not email or not password:
            return jsonify({"message": "Email and password required"}), 400

        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            "SELECT * FROM users WHERE email=%s AND is_active=TRUE",
            (email,),
        )
        user = cursor.fetchone()

        cursor.close()
        conn.close()

        if not user:
            return jsonify({"message": "Invalid email or password"}), 401

        if not bcrypt.checkpw(
            password.encode("utf-8"), user["password_hash"].encode("utf-8")
        ):
            return jsonify({"message": "Invalid email or password"}), 401

        token = create_access_token(identity=str(user["id"]))

        return jsonify(
            {
                "token": token,
                "user": {
                    "id": user["id"],
                    "name": user["name"],
                    "email": user["email"],
                    "role": user["role"],
                    "location": user["location"],
                    "created_at": str(user["created_at"]),
                },
            }
        ), 200

    except Exception as e:
        return jsonify({"message": f"Server error: {str(e)}"}), 500


# =========================
# PROFILE
# =========================
@auth_bp.route("/profile", methods=["GET"])
@jwt_required()
def profile():
    try:
        user_id = get_jwt_identity()

        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            """
            SELECT id,name,email,role,location,created_at
            FROM users WHERE id=%s
            """,
            (user_id,),
        )

        user = cursor.fetchone()

        cursor.close()
        conn.close()

        if not user:
            return jsonify({"message": "User not found"}), 404

        user["created_at"] = str(user["created_at"])

        return jsonify(user), 200

    except Exception as e:
        return jsonify({"message": f"Server error: {str(e)}"}), 500