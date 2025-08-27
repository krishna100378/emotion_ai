# Firebase Setup Guide for Emotion AI App

## Step 1: Get Firebase Configuration

1. Go to your Firebase Console: https://console.firebase.google.com/project/emotion-ai-2211d/
2. Click on the gear icon (⚙️) next to "Project Overview" in the left sidebar
3. Select "Project settings"
4. Scroll down to "Your apps" section
5. Click "Add app" and select the platforms you want to support:
   - **Android**: Use package name `com.example.emotion_detection_ai`
   - **iOS**: Use bundle ID `com.example.emotionDetectionAi`
   - **Web**: Add web app

## Step 2: Download Configuration Files

### For Android:
1. Download `google-services.json`
2. Place it in `android/app/` directory

### For iOS:
1. Download `GoogleService-Info.plist`
2. Place it in `ios/Runner/` directory

### For Web:
1. Copy the configuration values from the web app setup

## Step 3: Update Firebase Options

Replace the placeholder values in `lib/firebase_options.dart` with your actual Firebase configuration:

```dart
// Example for Android (replace with your actual values):
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIzaSyC...', // Your actual API key
  appId: '1:123456789:android:abcdef...', // Your actual app ID
  messagingSenderId: '123456789', // Your actual sender ID
  projectId: 'emotion-ai-2211d', // Your project ID
  storageBucket: 'emotion-ai-2211d.appspot.com', // Your storage bucket
);
```

## Step 4: Enable Firebase Services

In your Firebase Console, enable these services:

### Authentication:
- ✅ Already enabled (Email/Password, Phone, Google)

### Firestore Database:
1. Go to "Firestore Database" in the left sidebar
2. Click "Create database"
3. Choose "Start in test mode" for development
4. Select a location close to your users

### Storage:
1. Go to "Storage" in the left sidebar
2. Click "Get started"
3. Choose "Start in test mode" for development
4. Select the same location as Firestore

## Step 5: Update Security Rules

### Firestore Rules:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /audio_files/{document} {
      allow read, write: if request.auth != null && request.auth.uid == resource.data.userId;
    }
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### Storage Rules:
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /audio/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Step 6: Test the Setup

1. Run `flutter pub get` to install dependencies
2. Run `flutter run` to test the app
3. Try signing in with email/password
4. Test audio import functionality

## Troubleshooting

### Common Issues:
1. **"Firebase not available" error**: Check that `google-services.json` is in the correct location
2. **Authentication fails**: Verify that Email/Password provider is enabled in Firebase Console
3. **Storage upload fails**: Check Storage rules and ensure Storage is enabled
4. **Firestore errors**: Verify Firestore is created and rules are set correctly

### Get Configuration Values:
- **API Key**: Found in Project Settings > General > Your apps
- **Project ID**: Found in Project Settings > General (emotion-ai-2211d)
- **Storage Bucket**: Usually `{project-id}.appspot.com`
- **Sender ID**: Found in Project Settings > Cloud Messaging

## Next Steps

Once Firebase is configured:
1. Test authentication flow
2. Test audio file upload to Firebase Storage
3. Test saving analysis results to Firestore
4. Implement data synchronization between local and cloud storage
