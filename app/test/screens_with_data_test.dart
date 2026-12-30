// Renders the data-driven screens (which normally need a live Supabase) against
// a fake PostgREST backend: realistic rows, an empty database, and a server
// error. Guards against overflow, thrown exceptions and dead states.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zenviq/main.dart';
import 'package:zenviq/screens/analytics_screen.dart';
import 'package:zenviq/screens/crypto_options_screen.dart';
import 'package:zenviq/screens/guide_screen.dart';
import 'package:zenviq/screens/home_screen.dart';
import 'package:zenviq/screens/new_listing_shorts_screen.dart';
import 'package:zenviq/screens/profile_screen.dart';
import 'package:zenviq/screens/signal_detail_screen.dart';
import 'package:zenviq/screens/signals_screen.dart';
import 'package:zenviq/services/push_notification_service.dart';
import 'package:zenviq/theme/app_theme.dart';
import 'package:zenviq/widgets/signal_card.dart';
import 'package:zenviq/widgets/ui.dart';

import 'helpers/fonts.dart';

enum _Mode { data, empty, error, offline }

_Mode _mode = _Mode.data;
bool _tradesDeleted = false;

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

/// The 12 months before this one. The oldest three have no split per algo.
List<Map<String, dynamic>> _summaries(String market) {
  final now = DateTime.now().toUtc();
  return [
    for (var m = 1; m <= 12; m++)
      {
        'month': DateTime.utc(now.year, now.month - m)
            .toIso8601String()
            .substring(0, 10),
        'market': market,
        'trades': 40,
        'wins': 14,
        'losses': 22,
        'expired': 4,
        'win_rate': 38.9,
        'pnl': m.isEven ? 21.4 : -8.2,
        'pnl_unit': 'pct',
        'total_r': m.isEven ? 6.5 : -3.0,
        'best': 9.0,
        'worst': -4.5,
        'by_algo': market != 'crypto' || m > 9
            ? null
            : {
                'donchian': {
                  'trades': 24, 'wins': 8, 'losses': 12, 'expired': 4, //
                  'pnl': 30.0, 'total_r': 5.0, 'lost_r': 10.0,
                },
                'algo3': {
                  'trades': 16, 'wins': 6, 'losses': 10, 'expired': 0, //
                  'pnl': -8.6, 'total_r': -1.5, 'lost_r': 10.0,
                },
              },
      },
  ];
}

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
    if (_mode == _Mode.offline) throw const SocketException('Failed host lookup');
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
              'trade_signals' ||
              'new_listing_shorts' when _tradesDeleted =>
                <Map<String, dynamic>>[],
              'trade_signals' => _signals(),
              'crypto_option_signals' => _options(),
              'new_listing_shorts' => _shorts(),
              'monthly_summary' => _summaries(
                  request.url.queryParameters['market']!.replaceFirst('eq.', '')),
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

  // Lets the fake network answer. The Supabase client does real async work the
  // fake clock cannot advance, so give it real time between pumps.
  Future<void> settle(WidgetTester tester, [int rounds = 6]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> pumpScreen(WidgetTester tester, Widget screen,
      {double w = 360, double scale = 1, bool dark = true}) async {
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
    await settle(tester);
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

  group('behaviour', () {
    setUp(() => _mode = _Mode.data);

    testWidgets('tapping a signal opens its detail page', (tester) async {
      await pumpScreen(tester, HomeScreen(onViewAllSignals: () {}));
      await tester.tap(find.byType(SignalCard).first);
      await settle(tester, 2);
      expect(find.byType(SignalDetailScreen), findsOneWidget);
    });

    testWidgets('Home compares the engines side by side', (tester) async {
      await pumpScreen(tester, HomeScreen(onViewAllSignals: () {}));
      final card = find.ancestor(
          of: find.text('Algo comparison'), matching: find.byType(AppCard));
      for (final text in [
        'Algo 1', 'Algo 2', 'Algo 3', 'Algo 4', //
        'Breakout 1:2', 'Squeeze 1:2.1', 'W / L', 'Win', 'PF', 'Net',
      ]) {
        expect(find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
            reason: text);
      }
    });

    testWidgets('every statistic outlives the trades it came from',
        (tester) async {
      _tradesDeleted = true;
      addTearDown(() => _tradesDeleted = false);
      Future<void> expectOn(Widget screen, List<String> texts,
          {String? tab}) async {
        await tester.pumpWidget(const SizedBox());
        await pumpScreen(tester, screen);
        if (tab != null) {
          await tester.tap(find.text(tab));
          await tester.pump();
        }
        for (final text in texts) {
          expect(find.text(text), findsWidgets, reason: '$screen: $text');
        }
      }

      // 12 months of 14 won and 22 lost, 9 of them split per algo.
      await expectOn(HomeScreen(onViewAllSignals: () {}), [
        '168', '264', '480', '39% win rate', //
        'Algo comparison', '72 / 108', '1.50', '+45.0R', '54 / 90', '0.85',
      ]);
      await expectOn(const ProfileScreen(), ['480', '168', '264', '39%']);
      await expectOn(const AnalyticsScreen(), [
        'Algo breakdown', '72 / 108', '1.50', '126 / 198', //
        'Monthly results', '14 / 22',
      ]);
      await expectOn(const AnalyticsScreen(),
          ['168', '264', 'No closed shorts in the last 90 days'],
          tab: 'Shorts');
      await expectOn(const NewListingShortsScreen(),
          ['Statistics', '168', '264', 'The list below covers the last 90 days.']);
    });

    testWidgets('three-digit results fit a small phone without scrolling',
        (tester) async {
      await pumpScreen(
        tester,
        const Padding(
          padding: EdgeInsets.all(20),
          child: AppCard(
            child: ResultTable(
              headers: ['Algo', 'W / L', 'Win', 'PF', 'Net'],
              rows: [
                ('Algo 3', 'Trend short 1:2', ['56 / 132', '30%', '0.69', '-12.3R']),
              ],
            ),
          ),
        ),
      );
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scroll.position.maxScrollExtent, 0);
    });

    testWidgets('Profile keeps its settings when the numbers do not load',
        (tester) async {
      await pumpScreen(tester, const ProfileScreen());
      expect(find.text('Signal statistics'), findsOneWidget);
      expect(find.text('Win rate'), findsOneWidget);

      _mode = _Mode.error;
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, const ProfileScreen());
      expect(find.text('Signal statistics'), findsNothing);
      await tester.tap(find.text('How signals work'));
      await settle(tester, 2);
      expect(find.byType(GuideScreen), findsOneWidget);
    });

    testWidgets('filter counts follow the other filters', (tester) async {
      // Wide enough to show every filter without scrolling.
      await pumpScreen(tester, const SignalsScreen(), w: 500);
      expect(find.text('All 70'), findsOneWidget);

      await tester.tap(find.text('Algo 3'));
      await tester.pump();
      expect(find.text('All 14'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.text('No matching signals'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pump();
      expect(find.text('All 70'), findsOneWidget);
    });

    testWidgets('offline says so and recovers', (tester) async {
      _mode = _Mode.offline;
      await pumpScreen(tester, const SignalsScreen());
      await settle(tester, 30); // the client retries for 7 seconds first
      expect(find.text('No connection'), findsOneWidget);

      _mode = _Mode.data;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.byType(SignalCard), findsWidgets);
    });

    testWidgets('a failed refresh keeps the numbers on screen', (tester) async {
      await pumpScreen(tester, const AnalyticsScreen());
      _mode = _Mode.error;
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);
      expect(find.text('Server error. Please try again.'), findsOneWidget);
      expect(find.text('Monthly results'), findsOneWidget);
    });

    testWidgets('tapping a push opens its tab, also from another page',
        (tester) async {
      await pumpScreen(tester, const MainShell());
      int tab() =>
          tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
      Future<void> tapPush(String type) async {
        PushNotificationService.tapped.value = type;
        await settle(tester, 4); // a closing page takes 0.8 s to leave
      }

      await tapPush('new_listing_short');
      expect(tab(), 2);
      await tapPush('something the app does not know');
      expect(tab(), 2);

      await tapPush('new_signal');
      expect(tab(), 1);
      await tester.tap(find.byType(SignalCard).hitTestable().first);
      await settle(tester, 2);
      expect(find.byType(SignalDetailScreen), findsOneWidget);
      await tapPush('short_result');
      expect(find.byType(SignalDetailScreen), findsNothing);
      expect(tab(), 2);
    });
  });
}
