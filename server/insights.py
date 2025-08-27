from flask import Blueprint, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from db import get_conn
from datetime import datetime, timedelta

bp = Blueprint('insights', __name__)

@bp.get('/insights')
@jwt_required()
def get_insights():
    email = get_jwt_identity()
    conn = get_conn()
    cur = conn.execute('SELECT id FROM users WHERE email = ?', (email,))
    user = cur.fetchone()
    if not user:
        conn.close()
        return jsonify({'error': 'user not found'}), 404
    cur = conn.execute('SELECT emotion, confidence, timestamp FROM history WHERE user_id = ?', (user['id'],))
    rows = [dict(r) for r in cur.fetchall()]
    conn.close()

    # distribution
    counts = {}
    for r in rows:
        emo = (r['emotion'] or '').lower()
        counts[emo] = counts.get(emo, 0) + 1
    total = sum(counts.values()) or 1
    distribution = {k: v / total for k, v in counts.items()}

    # weekly trend (last 7 days)
    today = datetime.utcnow().date()
    day_buckets = { (today - timedelta(days=i)).isoformat(): {'happy':0,'sad':0,'angry':0} for i in range(6,-1,-1) }
    for r in rows:
        try:
            day = datetime.fromisoformat(r['timestamp']).date().isoformat()
        except Exception:
            continue
        if day in day_buckets:
            emo = (r['emotion'] or '').lower()
            if emo in day_buckets[day]:
                day_buckets[day][emo] += 1
    weekly = [ {'day': d, **counts} for d, counts in day_buckets.items() ]

    # summary text
    happy_p = int(round((distribution.get('happy',0)*100)))
    sad_p = int(round((distribution.get('sad',0)*100)))
    angry_p = int(round((distribution.get('angry',0)*100)))
    summary = f"This week you were {happy_p}% happy, {sad_p}% sad, {angry_p}% angry."

    return jsonify({'distribution': distribution, 'weekly': weekly, 'summary': summary})
