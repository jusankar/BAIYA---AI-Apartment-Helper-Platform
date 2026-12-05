import 'core/config/app_module_config.dart';
import 'main.dart';

/// Dedicated Entry Point for the **Admin** APK (Deep Royal Purple theme & icon)
/// Run:   flutter run -t lib/main_admin.dart
/// Build: flutter build apk --flavor admin -t lib/main_admin.dart
void main() async {
  await launchBaiyaModuleApp(AppModuleType.admin);
}
