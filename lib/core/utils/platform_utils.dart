import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppPlatform {
  /// Returns true if current target platform is iOS.
  static bool isIOS(BuildContext context) {
    if (kIsWeb) return false;
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS;
  }

  /// Returns true if current target platform is Android.
  static bool isAndroid(BuildContext context) {
    if (kIsWeb) return false;
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.android;
  }

  /// System static check for iOS
  static bool get isIOSPlatform {
    if (kIsWeb) return false;
    return Platform.isIOS;
  }

  /// System static check for Android
  static bool get isAndroidPlatform {
    if (kIsWeb) return false;
    return Platform.isAndroid;
  }
}
