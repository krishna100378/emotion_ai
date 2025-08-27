from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required
from werkzeug.utils import secure_filename
import os

bp = Blueprint('emotion', __name__)

# Lazy import to speed startup if analysis isn't used
_model = None

def _load_model():
    global _model
    if _model is None:
        from speechbrain.pretrained.interfaces import foreign_class
        _model = foreign_class(
            source="speechbrain/emotion-recognition-wav2vec2-IEMOCAP",
            pymodule_file="custom_interface.py",
            classname="CustomEncoderWav2vec2Classifier",
        )

@bp.post('/analyze')
# Optional: allow analysis without JWT; uncomment to require auth
# @jwt_required()
def analyze():
    if 'file' not in request.files:
        return jsonify({'error': 'file missing'}), 400
    f = request.files['file']
    filename = secure_filename(f.filename)
    path = os.path.join('/tmp', filename)
    f.save(path)

    try:
        _load_model()
        out_prob, score, index, text_lab = _model.classify_file(path)
        # text_lab is label string; score is confidence
        return jsonify({'emotion': text_lab, 'confidence': float(score)})
    except Exception as e:
        return jsonify({'error': 'analysis_failed', 'detail': str(e)}), 500
    finally:
        try:
            os.remove(path)
        except Exception:
            pass
