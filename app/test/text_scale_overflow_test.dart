// Stress test: every shared card/widget must lay out without overflow on small
// phones, with large system font sizes (accessibility), in both themes.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenviq/models/crypto_option_signal.dart';
import 'package:zenviq/models/new_listing_short.dart';
import 'package:zenviq/models/signal.dart';
import 'package:zenviq/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenviq/screens/auth/login_screen.dart';
import 'package:zenviq/screens/auth/register_screen.dart';
import 'package:zenviq/screens/disclaimer_screen.dart';
import 'package:zenviq/screens/notification_settings_screen.dart';
import 'package:zenviq/screens/signal_detail_screen.dart';
import 'package:zenviq/widgets/crypto_option_card.dart';
import 'package:zenviq/widgets/disclaimer_banner.dart';
import 'package:zenviq/widgets/error_view.dart';
import 'package:zenviq/widgets/new_listing_short_card.dart';
import 'package:zenviq/widgets/signal_card.dart';

TradeSignal _sig(String strategy, SignalResult r, SignalDirection d,
        {bool confirmed = true}) =>
    TradeSignal(
      id: 'x',
      pair: 'DOGEUSDT',
      direction: d,
      entry: 0.123456,
      stopLoss: 0.118,
      takeProfit: 0.134,
      confidence: 75,
      timestamp: DateTime.now().subtract(const Duration(minutes: 57)),
      expiresAt: DateTime.now().add(const Duration(days: 2)),
      strategy: strategy,
      result: r,
      closePrice: r == SignalResult.pending ? null : 0.134,
      latestPrice: 0.125,
      entryConfirmed: confirmed,
    );

CryptoOptionSignal _opt(OptionResult r) => CryptoOptionSignal(
      id: 'x',
      symbol: 'BTCUSDT',
      side: OptionSide.put,
      strike: 81000,
      optionExpiry: DateTime.now().add(const Duration(days: 4)),
      instrument: 'BTC-8SEP26-81000-P',
      size: 0.427378,
      premiumUsd: 972.34,
      premiumCostUsd: 415.56,
      markIv: 31.21,
      spot: 81104.4,
      entry: 77307.7,
      stopPrice: 78243.64,
      targetPrice: 76137.76,
      maxLossUsd: 200,
      rsi: 49.88,
      atr: 467.97,
      result: r,
      pnlUsd: r == OptionResult.pending ? null : -123.45,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      expiresAt: DateTime.now().add(const Duration(days: 3)),
      note: 'Downtrend: Supertrend down, EMA9<EMA21, RSI lost 50, ADX 26.',
    );

NewListingShort _short(ShortResult r) => NewListingShort(
      id: 'x',
      symbol: 'DOSUSDT',
      listingDate: DateTime.now().subtract(const Duration(days: 33)),
      daysSinceListing: 32.8,
      entry: 0.2223,
      stopPrice: 0.28899,
      lockPrice: 0.11115,
      result: r,
      pnlPct: r == ShortResult.pending ? null : -27.0,
      exitReason: r == ShortResult.pending ? null : 'STOP',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      expiresAt: DateTime.now().add(const Duration(days: 28)),
      note: 'Listed 33d ago. Short at 0.2223.',
    );

// flutter_test renders every glyph as a full-em Ahem square, ~1.8x wider than
// Inter, which makes overflow tests fail for the wrong reason. Register the
// SDK's Roboto (close to Inter's width) under the names google_fonts asks for.
Future<void> _loadFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}'
      '/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async =>
      ByteData.sublistView(await File('$dir/$n.ttf').readAsBytes());
  final w = {
    'regular': 'roboto-regular',
    '500': 'roboto-medium',
    '600': 'roboto-bold',
    '700': 'roboto-bold',
    '800': 'roboto-black',
  };
  for (final e in w.entries) {
    final l = FontLoader('Inter_${e.key}')..addFont(f(e.value));
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  final cases = <String, Widget Function()>{
    for (final s in ['donchian', 'algo2', 'algo3', 'algo4', 'mean_reversion'])
      for (final r in SignalResult.values)
        for (final d in SignalDirection.values)
          'SignalCard $s/${r.name}/${d.name}': () =>
              SignalCard(signal: _sig(s, r, d)),
    'SignalCard unconfirmed': () => SignalCard(
        signal: _sig('algo2', SignalResult.pending, SignalDirection.long,
            confirmed: false)),
    for (final r in OptionResult.values)
      'CryptoOptionCard ${r.name}': () => CryptoOptionCard(signal: _opt(r)),
    for (final r in ShortResult.values)
      'NewListingShortCard ${r.name}': () =>
          NewListingShortCard(signal: _short(r)),
    'DisclaimerBanner': () => const DisclaimerBanner(),
    'ErrorBanner': () => ErrorBanner(error: Exception('boom'), onDismiss: () {}),
    'EmptyView': () => const EmptyView(
        title: 'No signals yet', subtitle: 'Check back soon for new setups.'),
  };

  for (final theme in {'dark': () => AppTheme.dark, 'light': () => AppTheme.light}.entries) {
    for (final w in [320.0, 360.0, 411.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final e in cases.entries) {
          testWidgets('${e.key} @${w.toInt()}dp x$scale ${theme.key}',
              (tester) async {
            tester.view.physicalSize = Size(w, 1600);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(MaterialApp(
              theme: theme.value(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                  body: SingleChildScrollView(child: e.value())),
            ));
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }

  // Whole screens on a short, narrow phone: the content must scroll, not clip.
  final screens = <String, Widget Function()>{
    'LoginScreen': () => const LoginScreen(),
    'RegisterScreen': () => const RegisterScreen(),
    'DisclaimerScreen': () => const DisclaimerScreen(),
    'DisclaimerScreen onboarding': () =>
        const DisclaimerScreen(isOnboarding: true),
    'NotificationSettingsScreen': () => const NotificationSettingsScreen(),
    for (final st in ['donchian', 'algo2', 'algo3', 'algo4'])
      for (final r in SignalResult.values)
        'SignalDetailScreen $st/${r.name}': () => SignalDetailScreen(
            signal: _sig(st, r, SignalDirection.short)),
  };
  for (final theme in {'dark': () => AppTheme.dark, 'light': () => AppTheme.light}.entries) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final e in screens.entries) {
        testWidgets('${e.key} @320x568 x$scale ${theme.key}', (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(
            theme: theme.value(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: e.value(),
          ));
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
