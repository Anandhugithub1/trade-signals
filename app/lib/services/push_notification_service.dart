import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Handles FCM token registration, Supabase storage, and user preference.
///
/// Setup required (one-time):
///   1. Create a Firebase project at console.firebase.google.com
///   2. Add Android app → download google-services.json → place in android/app/
///   3. Add iOS app    → download GoogleService-Info.plist → place in ios/Runner/
///   4. For Android: apply the Google Services plugin in android/app/build.gradle
///   5. Add your FCM Server Key to the backend .env as FCM_SERVER_KEY
class PushNotificationService {
  static const _prefKey = 'notifications_enabled';

  static FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  static SupabaseClient    get _db  => Supabase.instance.client;

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// `type` of a notification the user just tapped. MainShell opens the matching
  /// tab and sets this back to null.
  static final tapped = ValueNotifier<String?>(null);

  /// Call once from main() after Firebase.initializeApp().
  static Future<void> init() async {
    if (!isSupportedPlatform) return;
    // Before the permission request below, which waits for the user.
    void onTap(RemoteMessage m) => tapped.value = m.data['type'] as String?;
    FirebaseMessaging.onMessageOpenedApp.listen(onTap);
    final launchedBy = await _fcm.getInitialMessage();
    if (launchedBy != null) onTap(launchedBy);

    // Request OS-level permission
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _registerToken();
    }

    // Refresh token if FCM rotates it
    _fcm.onTokenRefresh.listen((newToken) => _saveToken(newToken));
  }

  /// Returns the current FCM token, or null if unavailable.
  static Future<String?> getToken() async {
    if (!isSupportedPlatform) return null;
    try {
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  /// Whether the user has notifications enabled (local preference).
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? true;
  }

  /// Saves the choice on the phone and on the server. Returns false, and keeps
  /// the old choice, when the server could not be told: it would keep sending.
  static Future<bool> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    final before = await isEnabled();
    await prefs.setBool(_prefKey, enabled);

    final token = await getToken();
    if (token != null && await _saveToken(token)) return true;
    await prefs.setBool(_prefKey, before);
    return false;
  }

  static Future<void> _registerToken() async {
    final token = await _fcm.getToken();
    if (token != null) await _saveToken(token);
  }

  static Future<bool> _saveToken(String token) async {
    final platform = kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android');
    // Reported on every registration/refresh (i.e. every cold start — see
    // init()'s doc comment) so a device's row always reflects whatever
    // build is CURRENTLY installed, not just whatever build first
    // registered it. This is the field that lets the backend skip pushing
    // new-feature notifications (e.g. "New Listing Shorts") to installs
    // that predate the feature — an old APK's code literally cannot send
    // this field, so its row simply never gets one. See the migration in
    // "short new listings/schema" for the full reasoning.
    int? buildNumber;
    try {
      final info = await PackageInfo.fromPlatform();
      buildNumber = int.tryParse(info.buildNumber);
    } catch (_) {
      // Unavailable on some platforms/environments — omit rather than fail
      // the whole token registration over it.
    }

    // Respect the user's saved choice: registration runs on every cold start,
    // and hard-coding true here silently re-enabled pushes they had turned off.
    final enabled = await isEnabled();

    try {
      await _db.from('notification_tokens').upsert(
        {
          'device_token': token,
          'platform': platform,
          'is_enabled': enabled,
          'build_number': ?buildNumber,
        },
        onConflict: 'device_token',
      ).timeout(const Duration(seconds: 15));
      debugPrint('[PushNotification] ✓ token saved ($platform, build=$buildNumber)  token=${token.substring(0, 20)}...');
      return true;
    } on PostgrestException catch (e) {
      // Common causes:
      // 42P01 = table doesn't exist (run the Supabase setup SQL)
      // 42501 = RLS blocked insert (add policy: allow anon insert)
      debugPrint('[PushNotification] ✗ Supabase error ${e.code}: ${e.message}');
      debugPrint('[PushNotification]   → If 42P01: run CREATE TABLE notification_tokens ...');
      debugPrint('[PushNotification]   → If 42501: add RLS policy allowing anon INSERT');
    } catch (e) {
      debugPrint('[PushNotification] ✗ token save failed: $e');
    }
    return false;
  }
}
