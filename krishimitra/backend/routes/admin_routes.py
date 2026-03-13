"""
Admin-only API routes.
"""
from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from utils.database import get_connection

admin_bp = Blueprint('admin', __name__)


def require_admin(user_id):
    conn = get_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT role FROM users WHERE id = %s", (user_id,))
    user = cursor.fetchone()
    cursor.close()
    conn.close()
    return user and user['role'] == 'admin'


@admin_bp.route('/stats', methods=['GET'])
@jwt_required()
def stats():
    user_id = get_jwt_identity()
    if not require_admin(user_id):
        return jsonify({'message': 'Admin access required'}), 403

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute("SELECT COUNT(*) as count FROM users WHERE role='farmer'")
        total_farmers = cursor.fetchone()['count']

        cursor.execute("SELECT COUNT(*) as count FROM crop_predictions")
        total_predictions = cursor.fetchone()['count']

        cursor.execute("SELECT COUNT(*) as count FROM disease_scans")
        total_disease_scans = cursor.fetchone()['count']

        cursor.execute("SELECT COUNT(*) as count FROM chat_logs")
        total_chats = cursor.fetchone()['count']

        # Recent activity
        cursor.execute("""
            SELECT predicted_crop, COUNT(*) as count 
            FROM crop_predictions 
            GROUP BY predicted_crop 
            ORDER BY count DESC LIMIT 5
        """)
        top_crops = cursor.fetchall()

        cursor.close()
        conn.close()

        return jsonify({
            'total_farmers': total_farmers,
            'total_predictions': total_predictions,
            'total_disease_scans': total_disease_scans,
            'total_chats': total_chats,
            'top_crops': top_crops,
        }), 200

    except Exception as e:
        return jsonify({'message': str(e)}), 500


@admin_bp.route('/users', methods=['GET'])
@jwt_required()
def users():
    user_id = get_jwt_identity()
    if not require_admin(user_id):
        return jsonify({'message': 'Admin access required'}), 403

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT id, name, email, role, location, created_at, is_active
            FROM users
            ORDER BY created_at DESC
        """)
        rows = cursor.fetchall()
        for r in rows:
            r['created_at'] = str(r['created_at'])
        cursor.close()
        conn.close()
        return jsonify({'users': rows}), 200
    except Exception as e:
        return jsonify({'message': str(e)}), 500


@admin_bp.route('/users/<int:target_id>/toggle', methods=['PUT'])
@jwt_required()
def toggle_user(target_id):
    user_id = get_jwt_identity()
    if not require_admin(user_id):
        return jsonify({'message': 'Admin access required'}), 403

    try:
        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT is_active FROM users WHERE id = %s", (target_id,))
        user = cursor.fetchone()
        if not user:
            return jsonify({'message': 'User not found'}), 404
        new_status = not user['is_active']
        cursor.execute("UPDATE users SET is_active = %s WHERE id = %s", (new_status, target_id))
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'message': 'User status updated', 'is_active': new_status}), 200
    except Exception as e:
        return jsonify({'message': str(e)}), 500
