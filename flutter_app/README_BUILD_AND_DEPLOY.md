# BAIYA — Separate Module APKs (`Baiya`, `Owner`, `Admin`), Custom Unified-Theme Icons & Build Guide

## 1. Module Color Themes & App Names
Each module has its own APK entry point, distinct color palette, and unified apartment-emblem launcher icon:
1. **Baiya** (`lib/main_baiya.dart`)
   - **App Name**: `Baiya`
   - **Module Color**: Deep Emerald Teal (`#047857`)
   - **Launcher Icon**: Emerald Teal Apartment Emblem + Helper Badge (`B`)
2. **Owner** (`lib/main_owner.dart`)
   - **App Name**: `Owner`
   - **Module Color**: Royal Indigo Blue (`#1D4ED8`)
   - **Launcher Icon**: Royal Blue Apartment Emblem + Resident Voice Badge (`O`)
3. **Admin** (`lib/main_admin.dart`)
   - **App Name**: `Admin`
   - **Module Color**: Deep Royal Purple (`#5B21B6`)
   - **Launcher Icon**: Royal Purple Apartment Emblem + Admin Shield Badge (`A`)

---

## 2. Generate the 3 Android App Icons & Configure APK Flavors
Run the included pure-Dart setup script once from your `flutter_app` directory:
```powershell
cd C:\Projects\BAIYA---AI-Apartment-Helper-Platform\flutter_app
dart run tool/configure_module_apks.dart
```
This automatically:
- Replaces the default Flutter icon with the new unified-theme Apartment Emblem icons in Emerald Teal (`Baiya`), Royal Blue (`Owner`), and Deep Purple (`Admin`).
- Configures 3 Android product flavors (`baiya`, `owner`, `admin`) with separate package IDs (`.baiya`, `.owner`, `.admin`) so all 3 APKs can be installed side-by-side on the same phone.

---

## 3. Run or Build Each Module APK

### Option A: Run Directly on Connected Android Device (`c2badf08`)
```powershell
# Run Baiya App (Emerald Teal)
flutter run -d c2badf08 -t lib/main_baiya.dart

# Run Owner App (Royal Blue)
flutter run -d c2badf08 -t lib/main_owner.dart

# Run Admin App (Deep Purple)
flutter run -d c2badf08 -t lib/main_admin.dart
```

### Option B: Build 3 Separate Installable APKs (with separate icons & app names)
After running `dart run tool/configure_module_apks.dart`:
```powershell
# 1. Build "Baiya" APK
flutter build apk --release --flavor baiya -t lib/main_baiya.dart

# 2. Build "Owner" APK
flutter build apk --release --flavor owner -t lib/main_owner.dart

# 3. Build "Admin" APK
flutter build apk --release --flavor admin -t lib/main_admin.dart
```
The 3 APKs will be generated in `build/app/outputs/flutter-apk/`:
- `app-baiya-release.apk` (Installed name: **Baiya**, Emerald Teal icon)
- `app-owner-release.apk` (Installed name: **Owner**, Royal Blue icon)
- `app-admin-release.apk` (Installed name: **Admin**, Deep Purple icon)
