import torch
import torchaudio
from speechbrain.pretrained.interfaces import foreign_class

class CustomEncoderWav2vec2Classifier(foreign_class):
    """Custom interface for emotion recognition model"""
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
    
    def classify_file(self, path):
        """Classify emotion from audio file path"""
        waveform = self.load_audio(path)
        return self.classify_batch(waveform)
    
    def load_audio(self, path):
        """Load and preprocess audio file"""
        waveform, sample_rate = torchaudio.load(path)
        
        # Resample if needed (model expects 16kHz)
        if sample_rate != 16000:
            resampler = torchaudio.transforms.Resample(sample_rate, 16000)
            waveform = resampler(waveform)
        
        # Convert to mono if stereo
        if waveform.shape[0] > 1:
            waveform = torch.mean(waveform, dim=0, keepdim=True)
        
        return waveform
