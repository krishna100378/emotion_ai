from flask import Flask, request, jsonify
from flask_cors import CORS
import os
import tempfile
import logging
import torch
import torchaudio
from transformers import AutoProcessor, AutoModelForAudioClassification

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

# You can swap this model to any HF audio-classification model fine-tuned for emotions
# Good starter: superb/wav2vec2-base-superb-er (speech emotion recognition)
HF_MODEL_ID = os.environ.get('HF_MODEL_ID', 'superb/wav2vec2-base-superb-er')

processor = None
model = None
id2label = None


def load_model():
    global processor, model, id2label
    logger.info(f"Loading model: {HF_MODEL_ID}")
    processor = AutoProcessor.from_pretrained(HF_MODEL_ID)
    model = AutoModelForAudioClassification.from_pretrained(HF_MODEL_ID)
    # Map id to label from config
    id2label = model.config.id2label
    logger.info("Model loaded.")


def load_audio_to_mono_16k(path: str):
    waveform, sample_rate = torchaudio.load(path)  # shape: [channels, time]
    if waveform.shape[0] > 1:
        waveform = torch.mean(waveform, dim=0, keepdim=True)
    if sample_rate != 16000:
        resampler = torchaudio.transforms.Resample(sample_rate, 16000)
        waveform = resampler(waveform)
    return waveform.squeeze(0), 16000  # [time], 16000


@app.route('/health', methods=['GET'])
def health():
    return jsonify({
        'status': 'healthy',
        'model': HF_MODEL_ID,
        'device': str(next(model.parameters()).device) if model is not None else 'none',
        'labels': list(id2label.values()) if id2label else [],
    })


@app.route('/analyze', methods=['POST'])
def analyze():
    try:
        if 'file' not in request.files:
            return jsonify({'error': 'No file uploaded'}), 400
        file = request.files['file']
        if file.filename == '':
            return jsonify({'error': 'Empty filename'}), 400

        with tempfile.NamedTemporaryFile(delete=False, suffix=os.path.splitext(file.filename)[1] or '.wav') as tmp:
            file.save(tmp.name)
            tmp_path = tmp.name

        try:
            # Load audio as mono 16k
            waveform, sr = load_audio_to_mono_16k(tmp_path)
            inputs = processor(waveform, sampling_rate=sr, return_tensors='pt')
            with torch.no_grad():
                logits = model(**inputs).logits  # [1, num_labels]
            probs = torch.softmax(logits, dim=-1)[0]
            top_idx = int(torch.argmax(probs).item())
            label = id2label[top_idx]
            confidence = float(probs[top_idx].item())

            # Normalize label to our expected set if desired
            normalized = label.lower()
            mapping = {
                'neu': 'neutral', 'neutral': 'neutral',
                'hap': 'happy', 'happy': 'happy',
                'sad': 'sad',
                'ang': 'angry', 'anger': 'angry', 'angry': 'angry',
                'fear': 'fear', 'dis': 'disgust', 'sur': 'surprise'
            }
            emotion = mapping.get(normalized, normalized)

            return jsonify({
                'emotion': emotion,
                'confidence': confidence,
                'raw_label': label,
                'labels': list(id2label.values()),
            })
        finally:
            try:
                os.unlink(tmp_path)
            except Exception:
                pass
    except Exception as e:
        logger.exception("analyze failed")
        return jsonify({'error': str(e)}), 500


if __name__ == '__main__':
    load_model()
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=True)
