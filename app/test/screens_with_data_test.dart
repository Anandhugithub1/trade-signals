// Renders the data-driven screens (which normally need a live Supabase) against
// a fake PostgREST backend: realistic rows, an empty database, and a server
// error. Guards against overflow, thrown exceptions and dead states.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zenviq/screens/analytics_screen.dart';
import 'package:zenviq/screens/crypto_options_screen.dart';
import 'package:zenviq/screens/home_screen.dart';
import 'package:zenviq/screens/new_listing_shorts_screen.dart';
import 'package:zenviq/screens/profile_screen.dart';
import 'package:zenviq/screens/signals_screen.dart';
import 'package:zenviq/theme/app_theme.dart';

import 'helpers/fonts.dart';

enum _Mode { data, empty, error }

_Mode _mode = _Mode.data;

String _ago(Duration d) => DateTime.now().toUtc().subtract(d).toIso8601String();
String _ahead(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

List<Map<String, dynamic>> _signals() {
  const pairs = [
    'BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'DOGEUSDT', 'BNBUSDT', 'XRPUSDT',
    'AVAXUSDT', 'LINKUSDT', '1000PEPEUSDT', 'TONUSDT',
  ];
  const strategies = ['donchian', 'algo2', 'algo3', 'algo4', 'mean_reversion'];
  const results = ['pending', 'pending', 'win', 'loss', 'expired', 'win', 'loss'];
  final rows = <Map<String, dynamic>>[];
  for (var i = 0; i < 70; i++) {
    final long = i % 3 != 0;
    final entry = 0.4 + (i % 7) * 13.37;
    final sl = entry * (long ? 0.955 : 1.045);
    final tp = entry * (long ? 1.09 : 0.91);
    final result = results[i % results.length];
    final confirmed = result != 'pending' || i % 4 != 0;
    rows.add({
      'id': 'sig-$i',
      'pair': pairs[i % pairs.length],
      'direction': long ? 'long' : 'short',
      'entry': entry,
      'stop_loss': sl,
      'take_profit': tp,
      'confidence': 60 + i % 35,
      'timestamp': _ago(Duration(hours: 3 + i * 31)),
      'expires_at': result == 'pending'
          ? _ahead(Duration(hours: 5 + i * 3))
          : _ago(Duration(hours: i)),
      'result': result,
      'close_price': result == 'win'
          ? tp
          : result == 'loss'
              ? sl
              : result == 'expired' && confirmed
                  ? entry * 1.01
                  : null,
      'latest_price': result == 'pending' ? entry * 1.012 : null,
      'entry_confirmed': confirmed,
      'strategy': strategies[i % strategies.length],
    });
  }
  return rows;
}

List<Map<String, dynamic>> _options() => [
      for (var i = 0; i < 4; i++)
        {
          'id': 'opt-$i',
          'symbol': i.isEven ? 'BTCUSDT' : 'ETHUSDT',
          'side': i % 3 == 0 ? 'CALL' : 'PUT',
          'strike': 81000 + i * 1000,
          'option_expiry': _ahead(Duration(days: 4 + i)),
          'instrument': 'BTC-8SEP26-${81000 + i * 1000}-P',
          'size': 0.427378,
          'premium_usd': 972.34,
          'premium_cost_usd': 415.56,
          'mark_iv': 31.21,
          'spot': 81104.4,
          'entry': 77307.7,
          'stop_price': 78243.64,
          'target_price': 76137.76,
          'max_loss_usd': 200,
          'rsi': 49.88,
          'atr': 467.97,
          'result': ['pending', 'win', 'loss', 'expired'][i],
          'pnl_usd': i == 0 ? null : (i == 1 ? 311.5 : -123.45),
          'entry_confirmed': true,
          'timestamp': _ago(Duration(hours: 2 + i * 20)),
          'expires_at': _ahead(Duration(days: 3)),
          'note': 'Downtrend: Supertrend down, EMA9<EMA21, RSI lost 50, ADX 26.',
        },
    ];

List<Map<String, dynamic>> _shorts() => [
      for (var i = 0; i < 6; i++)
        {
          'id': 'short-$i',
          'symbol': i.isEven ? 'DOSUSDT' : 'SOMETHINGLONGUSDT',
          'listing_date': _ago(Duration(days: 33 + i)),
          'days_since_listing': 32.8 + i,
          'entry': 0.2223,
          'stop_price': 0.28899,
          'lock_price': 0.11115,
          'result': ['pending', 'win', 'loss', 'expired', 'pending', 'win'][i],
          'pnl_pct': i == 0 || i == 4 ? null : (i.isEven ? -27.0 : 48.5),
          'exit_reason': i == 0 || i == 4 ? null : (i.isEven ? 'STOP' : 'LOCK'),
          'latest_price': 0.2,
          'timestamp': _ago(Duration(hours: 2 + i * 30)),
          'expires_at': _ahead(Duration(days: 28)),
          'note': 'Listed 33d ago. Short at 0.2223.',
        },
    ];

List<Map<String, dynamic>> _summaries() => [
      for (var m = 0; m < 12; m++)
        {
          'month': '2026-${(12 - m).toString().padLeft(2, '0')}',
          'market': 'crypto',
          'trades': 40 + m,
          'wins': 14 + m % 5,
          'losses': 22,
          'expired': 4,
          'win_rate': 35.5 + m,
          'pnl': m.isEven ? 21.4 : -8.2,
          'pnl_unit': 'pct',
          'total_r': m.isEven ? 6.5 : -3.0,
          'best': 9.0,
          'worst': -4.5,
        },
    ];

Map<String, dynamic> _sentiment() => {
      'id': 's1',
      'date': DateTime.now().toIso8601String(),
      'bullish_pct': 55,
      'neutral_pct': 25,
      'bearish_pct': 20,
      'fear_greed_value': 62,
      'fear_greed_label': 'Greed',
      'active_longs': 7,
      'active_shorts': 3,
      'dominant': 'bullish',
    };

class _FakeApi extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final table = request.url.pathSegments.last;
    Object body;
    var status = 200;
    if (_mode == _Mode.error) {
      status = 500;
      body = {'message': 'boom', 'code': 'XX000'};
    } else {
      final data = _mode == _Mode.empty
          ? <Map<String, dynamic>>[]
          : switch (table) {
              'trade_signals' => _signals(),
              'crypto_option_signals' => _options(),
              'new_listing_shorts' => _shorts(),
              'monthly_summary' => _summaries(),
              'market_sentiment' => [_sentiment()],
              _ => <Map<String, dynamic>>[],
            };
      final single = (request.headers['Accept'] ?? '').contains('pgrst.object');
      if (single && data.isEmpty) {
        status = 406;
        body = {'message': 'no rows', 'code': 'PGRST116'};
      } else {
        body = single ? data.first : data;
      }
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadTestFonts();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://fake.supabase.co',
      anonKey: 'fake',
      httpClient: _FakeApi(),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
  });

  final screens = <String, Widget Function()>{
    'HomeScreen': () => HomeScreen(onViewAllSignals: () {}),
    'SignalsScreen': () => const SignalsScreen(),
    'NewListingShortsScreen': () => const NewListingShortsScreen(),
    'AnalyticsScreen': () => const AnalyticsScreen(),
    'ProfileScreen': () => const ProfileScreen(),
    'CryptoOptionsScreen': () => const CryptoOptionsScreen(),
  };

  // Runs [body] and returns the framework errors it raised, each with the first
  // location in our own code, so a failure names a file and line instead of
  // just "overflow". Must restore onError before the test body ends.
  Future<List<String>> collecting(Future<void> Function() body) async {
    final errs = <String>[];
    final seen = <String>{};
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      // Cheap on purpose: an overflow repeats every frame, and rendering the
      // full diagnostic dump each time makes a tall screen take minutes.
      final msg = d.exceptionAsString().split('\n').first;
      if (errs.length >= 20 || !seen.add(msg)) return;
      final where = RegExp(r'lib/[\w/]+\.dart:\d+')
          .firstMatch(d.toString())
          ?.group(0);
      errs.add('$msg @ ${where ?? '?'}');
    };
    try {
      await body();
    } finally {
      FlutterError.onError = old;
    }
    return errs;
  }

  Future<void> pumpScreen(WidgetTester tester, Widget screen,
      {required double w, required double scale, required bool dark}) async {
    tester.view.physicalSize = Size(w, 5000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: screen),
    ));
    // Let the fake network answer and the staggered fade-ins finish.
    // The Supabase client does real async work the fake clock cannot advance,
    // so give it real time between pumps.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  for (final e in screens.entries) {
    for (final dark in [true, false]) {
      for (final w in [320.0, 360.0, 411.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets(
              '${e.key} data @${w.toInt()}dp x$scale ${dark ? 'dark' : 'light'}',
              (tester) async {
            _mode = _Mode.data;
            final errs = await collecting(() => pumpScreen(tester, e.value(),
                w: w, scale: scale, dark: dark));
            expect(errs, isEmpty);
            // Something real was drawn, not a spinner or an error.
            expect(find.byType(CircularProgressIndicator), findsNothing);
            expect(find.textContaining('boom'), findsNothing);
          });
        }
      }
    }
    for (final mode in [_Mode.empty, _Mode.error]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('${e.key} ${mode.name} @320dp x$scale', (tester) async {
          _mode = mode;
          final errs = await collecting(() => pumpScreen(tester, e.value(),
              w: 320, scale: scale, dark: true));
          expect(errs, isEmpty);
        });
      }
    }
  }
}
