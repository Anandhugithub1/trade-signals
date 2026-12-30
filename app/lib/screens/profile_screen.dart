import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../models/monthly_summary.dart';
import '../models/signal.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../utils/remote_data.dart';
import '../widgets/error_view.dart';
import '../widgets/shimmer.dart';
import '../widgets/ui.dart';
import 'guide_screen.dart';
import 'notification_settings_screen.dart';

/// Signal statistics and settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with RemoteData<ProfileScreen, Results<TradeSignal>> {
  static final _app = PackageInfo.fromPlatform();

  @override
  Future<Results<TradeSignal>> fetch() => SupabaseService.fetchResults();

  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const PageTitle('Profile'),
              const SizedBox(height: 16),
              // The settings below must work without a connection.
              if (error != null)
                AppCard(child: ErrorView(error: error!, onRetry: refresh))
              else if (data == null)
                const ShimmerBox(height: 150)
              else
                _Statistics(data!.record),
              const SizedBox(height: 12),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: ThemeController.mode,
                      builder: (_, mode, _) => SwitchListTile(
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Dark mode'),
                        value: mode == ThemeMode.dark,
                        onChanged: (_) => ThemeController.toggle(),
                      ),
                    ),
                    for (final (icon, label, onTap) in [
                      (
                        Icons.notifications_none_rounded,
                        'Notifications',
                        () => open(const NotificationSettingsScreen()),
                      ),
                      (
                        Icons.menu_book_outlined,
                        'How signals work',
                        () => open(const GuideScreen()),
                      ),
                      (
                        Icons.warning_amber_rounded,
                        'Risk disclaimer',
                        () => Navigator.of(context).pushNamed('/disclaimer/info'),
                      ),
                    ]) ...[
                      const Divider(),
                      ListTile(
                        leading: Icon(icon),
                        title: Text(label),
                        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                        onTap: onTap,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FutureBuilder(
                future: _app,
                builder: (context, snap) {
                  final app = snap.data;
                  return Text(
                    'Zenviq${app == null ? '' : ' ${app.version} (${app.buildNumber})'}\n'
                    'Research signals, not financial advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: context.colors.t2, fontSize: 12, height: 1.5),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Statistics extends StatelessWidget {
  final List<RecordEntry> record;

  const _Statistics(this.record);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = totalOf(record);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('Signal statistics', note: recordPeriod(record)),
          const SizedBox(height: 12),
          StatRow([
            ('Total', '${s.total}', null),
            ('Won', '${s.wins}', c.long),
            ('Lost', '${s.losses}', c.short),
            ('Win rate', s.winRateLabel, null),
          ], valueSize: 18),
          if (s.closed > 0) ...[
            const SizedBox(height: 14),
            SplitBar([(s.wins, c.long), (s.losses, c.short)]),
          ],
          const SizedBox(height: 10),
          Text(
            'Based on ${s.closed} closed trades. ${s.pending} more are open and '
            '${s.expired} expired.',
            style: TextStyle(color: c.t2, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
