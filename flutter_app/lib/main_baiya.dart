import 'core/config/app_module_config.dart';
import 'main.dart';

/// Dedicated Entry Point for the **Baiya** APK (Emerald Teal theme & icon)
/// Run:   flutter run -t lib/main_baiya.dart
/// Build: flutter build apk --flavor baiya -t lib/main_baiya.dart
void main() async {
  await launchBaiyaModuleApp(AppModuleType.baiya);
}
