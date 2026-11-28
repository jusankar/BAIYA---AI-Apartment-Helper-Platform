import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() async {
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp();

    // Production monitoring with Firebase Crashlytics (Section 3 & 15 Phase 5)
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    runApp(const ProviderScope(child: BaiyaMobileApp()));
  }, (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  });
}

class BaiyaMobileApp extends ConsumerWidget {
  const BaiyaMobileApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'BAIYA',
      debugShowCheckedModeBanner: false,
      theme: BaiyaAppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
