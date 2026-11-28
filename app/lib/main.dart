import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/supabase_config.dart';
import 'firebase_options.dart';
import 'services/push_notification_service.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'theme/theme_controller.dart';
import 'screens/analytics_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/disclaimer_screen.dart';
import 'screens/home_screen.dart';
import 'screens/signals_screen.dart';
import 'screens/new_listing_shorts_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e) {
    debugPrint('[Main] Firebase init skipped: $e');
  }
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey, // ignore: deprecated_member_use
  );
  await ThemeController.load();
  if (firebaseReady) {
    try {
      await PushNotificationService.init();
    } catch (e) {
      debugPrint('[Main] PushNotificationService init skipped: $e');
    }
  }

  runApp(const ZenviqApp());
}

class ZenviqApp extends StatelessWidget {
  const ZenviqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ));
        return MaterialApp(
          title: 'Zenviq',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          // MVP opens directly into the main feed shell
          initialRoute: '/main',
          routes: {
            '/main': (_) => const MainShell(),
            '/disclaimer': (_) => const DisclaimerScreen(isOnboarding: true),
            '/disclaimer/info': (_) => const DisclaimerScreen(isOnboarding: false),
            // Auth routes kept for future use
            '/login': (_) => const LoginScreen(),
            '/register': (_) => const RegisterScreen(),
          },
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  late final List<Widget> _screens = [
    HomeScreen(onViewAllSignals: () => setState(() => _index = 1)),
    const SignalsScreen(),
    const NewListingShortsScreen(),
    const AnalyticsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border, width: 0.8)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          indicatorColor: c.isDark
              ? c.accentFill.withValues(alpha: 0.24)
              : c.accent.withValues(alpha: 0.12),
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
          height: 60,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: c.t3, size: 21),
              selectedIcon: Icon(Icons.home_rounded, color: c.t1, size: 21),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.candlestick_chart_outlined, color: c.t3, size: 21),
              selectedIcon: Icon(Icons.candlestick_chart_rounded, color: c.t1, size: 21),
              label: 'Signals',
            ),
            NavigationDestination(
              icon: Icon(Icons.trending_down_outlined, color: c.t3, size: 21),
              selectedIcon: Icon(Icons.trending_down_rounded, color: c.t1, size: 21),
              label: 'Shorts',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined, color: c.t3, size: 21),
              selectedIcon: Icon(Icons.insights_rounded, color: c.t1, size: 21),
              label: 'Analytics',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: c.t3, size: 21),
              selectedIcon: Icon(Icons.person_rounded, color: c.t1, size: 21),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
