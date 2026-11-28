import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenviq/models/signal.dart';
import 'package:zenviq/screens/disclaimer_screen.dart';
import 'package:zenviq/screens/notification_settings_screen.dart';
import 'package:zenviq/screens/signal_detail_screen.dart';
import 'package:zenviq/theme/app_colors.dart';
import 'package:zenviq/theme/app_theme.dart';
import 'package:zenviq/theme/theme_controller.dart';
import 'package:zenviq/widgets/disclaimer_banner.dart';

TradeSignal _samplePending() => TradeSignal(
      id: 'sig-1',
      pair: 'SOLUSDT',
      direction: SignalDirection.long,
      entry: 185.5,
      stopLoss: 179.0,
      takeProfit: 198.5,
      confidence: 80,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      expiresAt: DateTime.now().add(const Duration(days: 3)),
      strategy: 'algo4',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  for (final entry in [('dark', () => AppTheme.dark), ('light', () => AppTheme.light)]) {
    final (modeName, themeBuilder) = entry;
    testWidgets('DisclaimerBanner renders cleanly in $modeName theme',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeBuilder(),
          home: const Scaffold(body: DisclaimerBanner()),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Read more'), findsOneWidget);
    });

    testWidgets('SignalDetailScreen renders working actions in $modeName theme',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeBuilder(),
          home: SignalDetailScreen(signal: _samplePending()),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Copy Trade Levels'), findsOneWidget);
      expect(find.text('Alert Preferences'), findsOneWidget);

      await tester.tap(find.text('Copy Trade Levels'));
      await tester.pump();
      expect(find.text('Signal levels copied to clipboard'), findsOneWidget);
    });

    testWidgets('DisclaimerScreen renders cleanly in $modeName theme',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: themeBuilder(),
          home: const DisclaimerScreen(isOnboarding: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('I Understand, Trade Responsibly'), findsOneWidget);
    });
  }

  testWidgets('NotificationSettingsScreen handles unavailable Firebase cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const NotificationSettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Push Notifications'), findsOneWidget);
  });

  test('AppColors original tokens and ThemeController toggle work cleanly',
      () async {
    expect(AppColors.dark.algo4, isNot(AppColors.light.algo4));
    expect(AppColors.dark.accentFill, const Color(0xFF2563EB));
    expect(AppColors.dark.bg, const Color(0xFF0A0F1A));
    expect(AppColors.dark.card, const Color(0xFF162032));
    expect(AppColors.dark.long, const Color(0xFF22C55E));
    expect(ThemeController.mode.value, ThemeMode.dark);
    await ThemeController.toggle();
    expect(ThemeController.mode.value, ThemeMode.light);
    await ThemeController.toggle();
    expect(ThemeController.mode.value, ThemeMode.dark);
  });
}
