import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../services/push_notification_service.dart';
import '../theme/app_colors.dart';
import '../widgets/ui.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _busy = true;
  bool _enabled = true;
  bool _granted = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The user may come back from the phone settings with permission granted.
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    var granted = false;
    var enabled = true;
    try {
      if (PushNotificationService.isSupportedPlatform) {
        final settings = await FirebaseMessaging.instance.getNotificationSettings();
        granted =
            settings.authorizationStatus == AuthorizationStatus.authorized ||
                settings.authorizationStatus == AuthorizationStatus.provisional;
      }
      enabled = await PushNotificationService.isEnabled();
    } catch (_) {
      // Push is unavailable on desktop and without Firebase.
    }
    if (!mounted) return;
    final justAllowed = !_busy && granted && !_granted;
    setState(() {
      _granted = granted;
      _enabled = enabled;
      _busy = false;
    });
    // The server does not know this phone yet: at launch it was not allowed.
    if (justAllowed && enabled) await _toggle(true);
  }

  Future<void> _toggle(bool value) async {
    setState(() {
      _busy = true;
      _enabled = value;
    });
    final saved = await PushNotificationService.setEnabled(value);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!saved) _enabled = !value;
    });
    if (!saved) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(
          content: Text('Could not change this. Check your internet and try again.'),
          behavior: SnackBarBehavior.floating,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            if (!_busy && !_granted) ...[
              AppCard(
                bar: c.gold,
                color: c.goldBg,
                child: Text(
                  'Notifications are blocked for Zenviq. Allow them in your phone '
                  'settings to get alerts.',
                  style: TextStyle(color: c.t1, fontSize: 14, height: 1.45),
                ),
              ),
              const SizedBox(height: 12),
            ],
            AppCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                title: const Text('Push Notifications'),
                subtitle: const Text('For everything listed below'),
                value: _enabled && _granted,
                onChanged: _busy || !_granted ? null : _toggle,
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('What you get'),
            const SizedBox(height: 8),
            const AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.candlestick_chart_outlined),
                    title: Text('New signals'),
                    subtitle: Text('When an engine finds a trade'),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.flag_outlined),
                    title: Text('Closed signals'),
                    subtitle: Text('Target hit, stop hit or time limit reached'),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.trending_down_rounded),
                    title: Text('New listing shorts'),
                    subtitle: Text('When one opens and when it closes'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
