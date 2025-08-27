from flask import Blueprint, request, jsonify
from flask_jwt_extended import create_access_token
from werkzeug.exceptions import BadRequest
import bcrypt
from db import get_conn

bp = Blueprint('auth', __name__)

@bp.post('/signup')
def signup():
    data = request.get_json(silent=True) or {}
    name = data.get('name')
    email = data.get('email')
    password = data.get('password')
    if not all([name, email, password]):
        raise BadRequest('name, email, password required')
    pw_hash = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
    conn = get_conn()
    try:
        conn.execute('INSERT INTO users (name, email, password_hash) VALUES (?, ?, ?)', (name, email, pw_hash))
        conn.commit()
    except Exception as e:
        return jsonify({'error': 'email already exists'}), 409
    finally:
        conn.close()
    token = create_access_token(identity=email)
    return jsonify({'token': token})

@bp.post('/login')
def login():
    data = request.get_json(silent=True) or {}
    email = data.get('email')
    password = data.get('password')
    if not all([email, password]):
        raise BadRequest('email, password required')
    conn = get_conn()
    cur = conn.execute('SELECT * FROM users WHERE email = ?', (email,))
    row = cur.fetchone()
    conn.close()
    if not row:
        return jsonify({'error': 'invalid credentials'}), 401
    if not bcrypt.checkpw(password.encode('utf-8'), row['password_hash'].encode('utf-8')):
        return jsonify({'error': 'invalid credentials'}), 401
    token = create_access_token(identity=email)
    return jsonify({'token': token})
