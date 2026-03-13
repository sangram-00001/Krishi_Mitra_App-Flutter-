"""
Crop recommendation API routes.
"""
from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from utils.ml_loader import predict_crop
from utils.database import get_connection

crop_bp = Blueprint('crop', __name__)


@crop_bp.route('/predict', methods=['POST'])
@jwt_required()
def predict():
    user_id = get_jwt_identity()
    data = request.get_json()

    required = ['N', 'P', 'K', 'ph', 'temperature', 'humidity', 'rainfall']
    for field in required:
        if field not in data:
            return jsonify({'message': f'Missing field: {field}'}), 400

    try:
        N = float(data['N'])
        P = float(data['P'])
        K = float(data['K'])
        ph = float(data['ph'])
        temperature = float(data['temperature'])
        humidity = float(data['humidity'])
        rainfall = float(data['rainfall'])
    except (ValueError, TypeError):
        return jsonify({'message': 'All values must be numeric'}), 400

    # Validate ranges
    if not (0 <= N <= 300):
        return jsonify({'message': 'Nitrogen (N) must be between 0 and 300'}), 400
    if not (0 <= P <= 300):
        return jsonify({'message': 'Phosphorus (P) must be between 0 and 300'}), 400
    if not (0 <= K <= 300):
        return jsonify({'message': 'Potassium (K) must be between 0 and 300'}), 400
    if not (0 <= ph <= 14):
        return jsonify({'message': 'pH must be between 0 and 14'}), 400

    features = [N, P, K, ph, temperature, humidity, rainfall]

    try:
        result = predict_crop(features)

        # Log to database
        try:
            conn = get_connection()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO crop_predictions 
                (user_id, nitrogen, phosphorus, potassium, ph, temperature, humidity, rainfall, 
                 predicted_crop, confidence)
                VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """, (user_id, N, P, K, ph, temperature, humidity, rainfall,
                  result['crop'], result['confidence']))
            conn.commit()
            cursor.close()
            conn.close()
        except Exception:
            pass  # Don't fail prediction if logging fails

        return jsonify(result), 200

    except Exception as e:
        return jsonify({'message': f'Prediction error: {str(e)}'}), 500


@crop_bp.route('/history', methods=['GET'])
@jwt_required()
def history():
    user_id = get_jwt_identity()
    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT id, nitrogen, phosphorus, potassium, ph, temperature, humidity, rainfall,
                   predicted_crop, confidence, created_at
            FROM crop_predictions
            WHERE user_id = %s
            ORDER BY created_at DESC
            LIMIT 20
        """, (user_id,))
        rows = cursor.fetchall()
        for r in rows:
            r['created_at'] = str(r['created_at'])
        cursor.close()
        conn.close()
        return jsonify({'predictions': rows}), 200
    except Exception as e:
        return jsonify({'message': str(e)}), 500
