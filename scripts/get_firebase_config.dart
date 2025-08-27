// Helper script to generate Firebase configuration
// Run this script to get the configuration values you need

import 'dart:io';

void main() {
  print('🔥 Firebase Configuration Helper 🔥');
  print('=====================================');
  print('');
  print('Follow these steps to get your Firebase configuration:');
  print('');
  print('1. Go to: https://console.firebase.google.com/project/emotion-ai-2211d/');
  print('2. Click the gear icon (⚙️) next to "Project Overview"');
  print('3. Select "Project settings"');
  print('4. Scroll down to "Your apps" section');
  print('5. Click "Add app" and select your platform:');
  print('');
  print('   For Android:');
  print('   - Package name: com.example.emotion_detection_ai');
  print('   - Download google-services.json to android/app/');
  print('');
  print('   For iOS:');
  print('   - Bundle ID: com.example.emotionDetectionAi');
  print('   - Download GoogleService-Info.plist to ios/Runner/');
  print('');
  print('   For Web:');
  print('   - Copy the configuration values shown');
  print('');
  print('6. Enable these services in Firebase Console:');
  print('   ✅ Authentication (already enabled)');
  print('   🔥 Firestore Database');
  print('   📁 Storage');
  print('');
  print('7. Update lib/firebase_options.dart with your values');
  print('');
  print('Configuration values you need:');
  print('- apiKey');
  print('- appId');
  print('- messagingSenderId');
  print('- projectId');
  print('- storageBucket');
  print('- authDomain (for web)');
  print('');
  print('Your project ID is: emotion-ai-2211d');
  print('Your storage bucket will be: emotion-ai-2211d.appspot.com');
  print('');
  print('Need help? Check FIREBASE_SETUP_GUIDE.md for detailed instructions.');
}
