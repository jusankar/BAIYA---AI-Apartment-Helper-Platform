import 'core/config/app_module_config.dart';
import 'main.dart';

/// Dedicated Entry Point for the **Owner** APK (Royal Indigo Blue theme & icon)
/// Run:   flutter run -t lib/main_owner.dart
/// Build: flutter build apk --flavor owner -t lib/main_owner.dart
void main() async {
  await launchBaiyaModuleApp(AppModuleType.owner);
}
