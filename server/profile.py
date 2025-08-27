from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from werkzeug.exceptions import BadRequest
from db import get_conn
import bcrypt

bp = Blueprint('profile', __name__)

@bp.get('/profile')
@jwt_required()
def get_profile():
    email = get_jwt_identity()
    conn = get_conn()
    cur = conn.execute('SELECT name, email FROM users WHERE email = ?', (email,))
    row = cur.fetchone()
    conn.close()
    if not row:
        return jsonify({'error': 'not found'}), 404
    return jsonify({'name': row['name'], 'email': row['email']})

@bp.post('/profile')
@jwt_required()
def update_profile():
    email = get_jwt_identity()
    data = request.get_json(silent=True) or {}
    name = data.get('name')
    password = data.get('password')
    if not name and not password:
        raise BadRequest('nothing to update')
    conn = get_conn()
    if name:
        conn.execute('UPDATE users SET name = ? WHERE email = ?', (name, email))
    if password:
        pw_hash = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        conn.execute('UPDATE users SET password_hash = ? WHERE email = ?', (pw_hash, email))
    conn.commit()
    conn.close()
    return jsonify({'status': 'ok'})
