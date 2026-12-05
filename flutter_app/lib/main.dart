import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/config/app_module_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';

Future<void> launchBaiyaModuleApp(AppModuleType flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  AppModuleConfig.setFlavor(flavor);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }

  // Restore saved login credentials/session from persistent device storage
  await AuthRepository.restorePersistedSessionOnLaunch();

  runApp(
    ProviderScope(
      overrides: [
        activeAppModuleProvider.overrideWith((ref) => flavor),
      ],
      child: const BaiyaMobileApp(),
    ),
  );
}

void main() async {
  await launchBaiyaModuleApp(AppModuleConfig.currentFlavor);
}

class BaiyaMobileApp extends ConsumerWidget {
  const BaiyaMobileApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final configuredFlavor = ref.watch(activeAppModuleProvider);
    final loggedInUser = ref.watch(loggedInUserProvider);

    // Determine effective module for distinct module color & title:
    // - If running a dedicated APK (Baiya, Owner, or Admin), use that module's theme
    // - If running the combined APK, dynamically switch theme color to the logged-in user's role
    final effectiveModule = configuredFlavor != AppModuleType.all
        ? configuredFlavor
        : AppModuleConfig.fromRole(loggedInUser?.role);

    return MaterialApp.router(
      title: AppModuleConfig.appName(effectiveModule),
      debugShowCheckedModeBanner: false,
      theme: BaiyaAppTheme.themeForModule(effectiveModule),
      routerConfig: router,
    );
  }
}
