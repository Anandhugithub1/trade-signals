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
  runApp(const ZenviqApp());

  // After runApp: this waits for the permission dialog and the network, and
  // kept the launch screen up until both were done.
  if (firebaseReady) {
    try {
      await PushNotificationService.init();
    } catch (e) {
      debugPrint('[Main] PushNotificationService init skipped: $e');
    }
  }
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

  // Push `type` sent by the backend -> index in _screens.
  static const _tabForPush = {
    'new_signal': 1,
    'signal_result': 1,
    'new_listing_short': 2,
    'short_result': 2,
  };

  @override
  void initState() {
    super.initState();
    PushNotificationService.tapped.addListener(_openTapped);
    _openTapped(); // the tap that started the app may already be there
  }

  @override
  void dispose() {
    PushNotificationService.tapped.removeListener(_openTapped);
    super.dispose();
  }

  void _openTapped() {
    final tab = _tabForPush[PushNotificationService.tapped.value];
    if (tab == null) return;
    PushNotificationService.tapped.value = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _index = tab);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border, width: 0.5)),
        ),
        // Any larger and 'Analytics' breaks over two lines on a narrow phone.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.1,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) {
              HapticFeedback.selectionClick();
              setState(() => _index = i);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.candlestick_chart_outlined),
                selectedIcon: Icon(Icons.candlestick_chart_rounded),
                label: 'Signals',
              ),
              NavigationDestination(
                icon: Icon(Icons.trending_down_rounded),
                label: 'Shorts',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
