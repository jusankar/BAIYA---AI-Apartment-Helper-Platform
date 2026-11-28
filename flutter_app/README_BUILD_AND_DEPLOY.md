# BAIYA — Native Flutter Mobile Application (Android & iOS) Setup & Deployment Guide

## 1. Prerequisites
- Flutter SDK `>= 3.24.0` (Dart `>= 3.4.0`)
- Android Studio / Xcode for native mobile compilation
- Firebase CLI (`npm install -g firebase-tools`) and FlutterFire CLI (`dart pub global activate flutterfire_cli`)

## 2. Configure Firebase for Android & iOS
```bash
cd flutter_app
flutterfire configure --project=exalted-scion-kmln4
```
This registers the Android (`google-services.json`) and iOS (`GoogleService-Info.plist`) applications and generates `lib/firebase_options.dart`.

## 3. Deploy Firestore Security Rules & Cloud Functions
```bash
firebase deploy --only firestore:rules
firebase functions:secrets:set GEMINI_API_KEY
firebase deploy --only functions
```

## 4. Android Permissions (`android/app/src/main/AndroidManifest.xml`)
Add microphone and active-session GPS permissions:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

## 5. iOS Permissions (`ios/Runner/Info.plist`)
```xml
<key>NSMicrophoneUsageDescription</key>
<string>BAIYA uses the microphone so House Owners can record voice requests in their spoken language.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>BAIYA measures work travel distance only during an active work session.</string>
```

## 6. Build Production Android APK / AAB & iOS IPA
```bash
# Build Android Release APK & Google Play App Bundle (AAB)
flutter build apk --release
flutter build appbundle --release

# Build iOS Release Archive
flutter build ipa --release
```
