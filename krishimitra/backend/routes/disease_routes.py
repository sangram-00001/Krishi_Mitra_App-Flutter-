"""
Leaf disease detection API routes.
"""
import os
import uuid
from flask import Blueprint, request, jsonify, current_app
from flask_jwt_extended import jwt_required, get_jwt_identity
from werkzeug.utils import secure_filename
from utils.ml_loader import predict_disease, preprocess_image
from utils.database import get_connection

disease_bp = Blueprint('disease', __name__)

ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp'}


def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


@disease_bp.route('/detect', methods=['POST'])
@jwt_required()
def detect():
    user_id = get_jwt_identity()

    if 'image' not in request.files:
        return jsonify({'message': 'No image file provided'}), 400

    file = request.files['image']
    if file.filename == '':
        return jsonify({'message': 'No file selected'}), 400

    if not allowed_file(file.filename):
        return jsonify({'message': 'Invalid file type. Use PNG, JPG, or JPEG'}), 400

    # Save image
    filename = f"{uuid.uuid4()}_{secure_filename(file.filename)}"
    upload_dir = current_app.config.get('UPLOAD_FOLDER', 'uploads')
    os.makedirs(upload_dir, exist_ok=True)
    image_path = os.path.join(upload_dir, filename)
    file.save(image_path)

    try:
        # Preprocess and predict
        image_array = preprocess_image(image_path)
        prediction = predict_disease(image_array)
        disease_name = prediction['disease']

        # Fetch treatment info from DB
        treatment_info = _get_disease_info(disease_name)

        # Log scan
        try:
            conn = get_connection()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO disease_scans (user_id, image_path, detected_disease, confidence)
                VALUES (%s, %s, %s, %s)
            """, (user_id, filename, disease_name, prediction['confidence']))
            conn.commit()
            cursor.close()
            conn.close()
        except Exception:
            pass

        result = {
            'disease': disease_name,
            'confidence': prediction['confidence'],
            'treatment': treatment_info.get('treatment', ''),
            'prevention': treatment_info.get('prevention', ''),
            'pesticides': _parse_pesticides(treatment_info.get('pesticides', '')),
            'description': treatment_info.get('description', ''),
            'severity': treatment_info.get('severity', 'medium'),
        }

        # Clean up uploaded file
        try:
            os.remove(image_path)
        except Exception:
            pass

        return jsonify(result), 200

    except Exception as e:
        try:
            os.remove(image_path)
        except Exception:
            pass
        return jsonify({'message': f'Detection error: {str(e)}'}), 500


def _get_disease_info(disease_name: str) -> dict:
    """Fetch disease treatment info from database."""
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        # Try exact match first
        cursor.execute("""
            SELECT treatment, prevention, pesticides, description, severity
            FROM disease_solutions WHERE disease_name = %s
        """, (disease_name,))
        row = cursor.fetchone()

        # Try partial match
        if not row:
            parts = disease_name.lower().split()
            for part in parts:
                if len(part) > 4:
                    cursor.execute("""
                        SELECT treatment, prevention, pesticides, description, severity
                        FROM disease_solutions 
                        WHERE LOWER(disease_name) LIKE %s
                        LIMIT 1
                    """, (f'%{part}%',))
                    row = cursor.fetchone()
                    if row:
                        break

        cursor.close()
        conn.close()

        return row or {
            'treatment': 'Consult a local agricultural expert for targeted treatment advice.',
            'prevention': 'Maintain good crop hygiene and monitor plants regularly.',
            'pesticides': 'Consult agricultural extension office for recommended products.',
            'description': 'Detected disease requires professional evaluation.',
            'severity': 'medium',
        }
    except Exception:
        return {}


def _parse_pesticides(pesticides_str: str) -> list:
    """Parse pesticide string into list."""
    if not pesticides_str:
        return []
    return [p.strip() for p in pesticides_str.split(',') if p.strip()]
