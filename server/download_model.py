#!/usr/bin/env python3
"""
Script to download and setup pre-trained emotion detection model
"""

import os
import requests
import zipfile
from pathlib import Path

def download_model():
    """Download pre-trained emotion detection model"""
    
    # Create models directory
    models_dir = Path(__file__).parent / "models"
    models_dir.mkdir(exist_ok=True)
    
    print("🔍 Setting up emotion detection model...")
    
    # Model URLs (you can replace with your preferred model)
    model_urls = {
        "emotion_model.h5": "https://github.com/your-repo/emotion-model/releases/download/v1.0/emotion_model.h5"
    }
    
    for filename, url in model_urls.items():
        model_path = models_dir / filename
        
        if model_path.exists():
            print(f"✅ {filename} already exists")
            continue
            
        try:
            print(f"📥 Downloading {filename}...")
            response = requests.get(url, stream=True)
            response.raise_for_status()
            
            with open(model_path, 'wb') as f:
                for chunk in response.iter_content(chunk_size=8192):
                    f.write(chunk)
                    
            print(f"✅ Downloaded {filename}")
            
        except Exception as e:
            print(f"❌ Failed to download {filename}: {e}")
            print("📝 You'll need to manually download a pre-trained model")
            print("🔗 Recommended sources:")
            print("   - Kaggle: RAVDESS emotion dataset")
            print("   - Hugging Face: Audio classification models")
            print("   - Your own trained model")

def create_mock_model():
    """Create a simple mock model for testing"""
    import tensorflow as tf
    from tensorflow.keras import layers, models
    
    print("🤖 Creating mock model for testing...")
    
    # Create a simple CNN model
    model = models.Sequential([
        layers.Conv2D(32, (3, 3), activation='relu', input_shape=(13, 130, 1)),
        layers.MaxPooling2D((2, 2)),
        layers.Conv2D(64, (3, 3), activation='relu'),
        layers.MaxPooling2D((2, 2)),
        layers.Conv2D(64, (3, 3), activation='relu'),
        layers.Flatten(),
        layers.Dense(64, activation='relu'),
        layers.Dropout(0.5),
        layers.Dense(4, activation='softmax')  # 4 emotions
    ])
    
    # Compile model
    model.compile(
        optimizer='adam',
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )
    
    # Save model
    models_dir = Path(__file__).parent / "models"
    models_dir.mkdir(exist_ok=True)
    model_path = models_dir / "emotion_model.h5"
    model.save(model_path)
    
    print(f"✅ Mock model saved to {model_path}")
    print("⚠️ This is a mock model - replace with real pre-trained model for production")

if __name__ == "__main__":
    print("🚀 Emotion Detection Model Setup")
    print("=" * 40)
    
    # Try to download real model first
    download_model()
    
    # If no model exists, create mock model
    models_dir = Path(__file__).parent / "models"
    if not (models_dir / "emotion_model.h5").exists():
        create_mock_model()
    
    print("\n✅ Setup complete!")
    print("🎯 Next steps:")
    print("   1. Install requirements: pip install -r requirements.txt")
    print("   2. Run the API: python emotion_api.py")
    print("   3. Test with Flutter app")
