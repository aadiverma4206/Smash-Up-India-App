import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';
import 'app/bindings/initial_binding.dart';
import 'core/config/env_config.dart';
import 'core/storage/preferences_service.dart';
import 'core/storage/database_service.dart';
import 'core/services/auth_service.dart';
import 'core/services/notification_service.dart';
import 'core/utils/app_logger.dart';
import 'firebase_options.dart';

Future<void> bootstrap({String envFile = '.env'}) async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Non-blocking MediaKit C++ native engine initialization
  Future.microtask(() {
    try {
      MediaKit.ensureInitialized();
    } catch (e) {
      AppLogger.warning('MediaKit background initialization skipped: $e');
    }
  });

  // 2. Initialize environment variables first
  try {
    await EnvConfig.init(envFile: envFile);
    AppLogger.info('⚡ Environment config loaded: ${EnvConfig.appName}');
  } catch (e) {
    AppLogger.warning(
        'Failed to load env config, falling back to defaults: $e');
  }

  // 3. Parallelize Core Storage (Preferences & SQLite DB) and Firebase initialization
  final prefs = PreferencesService();
  final dbService = DatabaseService();

  await Future.wait([
    prefs.init().catchError((e) {
      AppLogger.error('Failed to initialize SharedPreferences', e);
    }),
    dbService.init().catchError((e) {
      AppLogger.error('Failed to initialize SQLite Database', e);
    }),
    _initFirebaseSafely(),
  ]);

  Get.put<PreferencesService>(prefs, permanent: true);
  Get.put<DatabaseService>(dbService, permanent: true);

  try {
    InitialBinding().dependencies();
  } catch (e) {
    AppLogger.error('Failed to initialize InitialBinding dependencies', e);
  }

  try {
    await Get.find<AuthService>().init().timeout(const Duration(seconds: 3));
  } catch (e) {
    AppLogger.error('Failed to initialize AuthService', e);
  }
}

Future<void> _initFirebaseSafely() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 3));
      AppLogger.info('🔥 Firebase initialized successfully during bootstrap.');
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    AppLogger.warning(
        'Firebase initialization skipped or timed out during bootstrap: $e');
  }
}
