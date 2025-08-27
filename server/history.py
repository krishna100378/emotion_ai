from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from db import get_conn
from datetime import datetime

bp = Blueprint('history', __name__)

@bp.post('/history')
@jwt_required()
def add_history():
    email = get_jwt_identity()
    data = request.get_json(silent=True) or {}
    emotion = data.get('emotion')
    confidence = data.get('confidence')
    timestamp = data.get('timestamp') or datetime.utcnow().isoformat()
    if not emotion or confidence is None:
        return jsonify({'error': 'emotion and confidence required'}), 400
    conn = get_conn()
    cur = conn.execute('SELECT id FROM users WHERE email = ?', (email,))
    user = cur.fetchone()
    if not user:
        conn.close()
        return jsonify({'error': 'user not found'}), 404
    conn.execute(
        'INSERT INTO history (user_id, emotion, confidence, timestamp) VALUES (?, ?, ?, ?)',
        (user['id'], emotion, float(confidence), timestamp),
    )
    conn.commit()
    conn.close()
    return jsonify({'status': 'ok'})

@bp.get('/history')
@jwt_required()
def list_history():
    email = get_jwt_identity()
    conn = get_conn()
    cur = conn.execute('SELECT id FROM users WHERE email = ?', (email,))
    user = cur.fetchone()
    if not user:
        conn.close()
        return jsonify({'error': 'user not found'}), 404
    cur = conn.execute('SELECT emotion, confidence, timestamp FROM history WHERE user_id = ? ORDER BY timestamp DESC', (user['id'],))
    rows = [dict(r) for r in cur.fetchall()]
    # aggregate counts
    counts = {}
    for r in rows:
        emo = (r['emotion'] or '').lower()
        counts[emo] = counts.get(emo, 0) + 1
    conn.close()
    return jsonify({'items': rows, 'counts': counts})
