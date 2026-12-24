import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_logger.dart';

class EnvConfig {
  static const String _prefBaseUrlKey = 'app_custom_base_url';

  static String get appName =>
      dotenv.env['APP_NAME']?.trim() ?? 'SMASH UP INDIA';

  static String get baseUrl {
    final envUrl = dotenv.env['BASE_URL'];
    return _sanitizeUrl(envUrl);
  }

  static String get razorpayKeyId =>
      dotenv.env['RAZORPAY_KEY_ID']?.trim() ?? '';

  static int get connectTimeout {
    final val = dotenv.env['CONNECT_TIMEOUT']?.trim();
    return val != null ? (int.tryParse(val) ?? 15000) : 15000;
  }

  static int get receiveTimeout {
    final val = dotenv.env['RECEIVE_TIMEOUT']?.trim();
    return val != null ? (int.tryParse(val) ?? 15000) : 15000;
  }

  static String get whatsAppCommunityUrl =>
      dotenv.env['WHATSAPP_COMMUNITY_URL']?.trim() ??
      'https://whatsapp.com/channel/0029Va9pWnD5Ejy6K369WH1C';

  static String get instagramUrl =>
      dotenv.env['INSTAGRAM_URL']?.trim() ??
      'https://www.instagram.com/smashupindia';

  static String get instagramImageUrl =>
      dotenv.env['INSTAGRAM_IMAGE_URL']?.trim() ??
      'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcR3sM-oIZdxFmbw-7icFEvgIh_PFOM_oNSkb9jz_6k-ww&s=10';

  static String get whatsAppImageUrl =>
      dotenv.env['WHATSAPP_IMAGE_URL']?.trim() ??
      'https://play-lh.googleusercontent.com/Gqxk4T0uZsDwFp07DE-508hkyvcNmgFuRwPiwTEfF7D7OzGv1FdHDzEyMxNsSBZLOJlGpe3ULvVM2RgrRAlBqA=w480-h960-rw';

  static String get whatsAppImageBase64 =>
      dotenv.env['WHATSAPP_IMAGE_BASE64']?.trim() ?? '';

  /// Safely decodes base64 string handling data URI headers, whitespace, and padding normalization
  static Uint8List? decodeBase64Safe(String? raw) {
    if (raw == null) return null;
    var str = raw.trim();
    if (str.isEmpty) return null;

    if (str.contains('base64,')) {
      str = str.split('base64,').last;
    }

    str = str.replaceAll(RegExp(r'\s+'), '');
    if (str.isEmpty) return null;

    try {
      final normalized = base64.normalize(str);
      return base64Decode(normalized);
    } catch (_) {
      return null;
    }
  }

  static double get courtLocationLat {
    final val = dotenv.env['COURT_LOCATION_LAT']?.trim();
    return val != null ? (double.tryParse(val) ?? 21.232410) : 21.232410;
  }

  static double get courtLocationLng {
    final val = dotenv.env['COURT_LOCATION_LNG']?.trim();
    return val != null ? (double.tryParse(val) ?? 81.658647) : 81.658647;
  }

  static String get courtAddress =>
      dotenv.env['COURT_ADDRESS']?.trim() ??
      'VIP Road, In front of Ram Mandir, Babylon International, Raipur, CG';

  static String get courtMapsDirectionUrl {
    return 'https://www.google.com/maps/dir/?api=1&destination=$courtLocationLat,$courtLocationLng';
  }

  // --- Firebase Configurations ---
  static String get firebaseProjectId =>
      dotenv.env['FIREBASE_PROJECT_ID']?.trim() ?? 'smash-up-india';

  static String get firebaseStorageBucket =>
      dotenv.env['FIREBASE_STORAGE_BUCKET']?.trim() ??
      'smash-up-india.firebasestorage.app';

  static String get firebaseMessagingSenderId =>
      dotenv.env['FIREBASE_MESSAGING_SENDER_ID']?.trim() ?? '445926000796';

  static String get firebaseAuthDomain =>
      dotenv.env['FIREBASE_AUTH_DOMAIN']?.trim() ??
      'smash-up-india.firebaseapp.com';

  static String get firebaseAndroidApiKey =>
      dotenv.env['FIREBASE_ANDROID_API_KEY']?.trim() ??
      'AIzaSyDwiKMzhFxUhWW0phUnhTf6K4Kp5xH-Dbc';

  static String get firebaseAndroidAppId =>
      dotenv.env['FIREBASE_ANDROID_APP_ID']?.trim() ??
      '1:445926000796:android:f5d1987bec0334549c4559';

  static String get firebaseIosApiKey =>
      dotenv.env['FIREBASE_IOS_API_KEY']?.trim() ??
      'AIzaSyA8dg5_OUKFftnT_3OY3rkhJOI2WTKna-8';

  static String get firebaseIosAppId =>
      dotenv.env['FIREBASE_IOS_APP_ID']?.trim() ??
      '1:445926000796:ios:10c07f578e76053a9c4559';

  static String get firebaseIosBundleId =>
      dotenv.env['FIREBASE_IOS_BUNDLE_ID']?.trim() ?? 'in.zold.app';

  static String get firebaseWebApiKey =>
      dotenv.env['FIREBASE_WEB_API_KEY']?.trim() ??
      'AIzaSyDVDtJ4AJU7_CLLeVc2oc98XdzMPEHRT7U';

  static String get firebaseWebAppId =>
      dotenv.env['FIREBASE_WEB_APP_ID']?.trim() ??
      '1:246194507604:web:c81ea269b3aa0072e6c2c1';

  static String get firebaseWebMeasurementId =>
      dotenv.env['FIREBASE_WEB_MEASUREMENT_ID']?.trim() ?? 'G-YT4JFQZDZN';

  /// Sanitizes and extracts pure, valid HTTP/HTTPS URL from `.env` strings
  /// even if comments like `(For Android Emulator)` or `# local dev` were appended on the same line.
  static String _sanitizeUrl(String? raw) {
    if (raw == null) return '';
    var url = raw.trim();
    if (url.isEmpty) return '';

    // Strip inline comment starting with #
    if (url.contains('#')) {
      url = url.split('#').first.trim();
    }

    // Extract valid HTTP/HTTPS URL and drop any trailing descriptions/text
    final urlMatch = RegExp(r'https?://[^\s#()]+').firstMatch(url);
    if (urlMatch != null) {
      url = urlMatch.group(0) ?? url;
    }

    // Remove trailing slashes
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    return url;
  }

  static Future<void> init({String envFile = '.env'}) async {
    bool loaded = false;

    try {
      await dotenv.load(fileName: envFile);
      loaded = true;
      AppLogger.info('⚡ Environment file loaded successfully: $envFile');
    } catch (e) {
      AppLogger.warning('Failed to load $envFile: $e');
    }

    if (!loaded) {
      try {
        await dotenv.load(fileName: '.env.example');
        loaded = true;
        AppLogger.info('⚡ Fallback environment file loaded: .env.example');
      } catch (e) {
        AppLogger.warning('Failed to load .env.example fallback: $e');
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefBaseUrlKey);
    } catch (_) {}

    AppLogger.info('🚀 Active BASE_URL from .env: $baseUrl');
  }

  static Future<void> saveBaseUrl(String newUrl) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefBaseUrlKey);
    } catch (_) {}
  }

  static Future<void> resetBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefBaseUrlKey);
      AppLogger.info('🔄 Base URL set to .env default: $baseUrl');
    } catch (e) {
      AppLogger.error('Failed to reset Base URL', e);
    }
  }
}
