import '../models/monthly_summary.dart';
import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/signal.dart';
import '../models/market_sentiment.dart';
import '../models/crypto_option_signal.dart';
import '../models/new_listing_short.dart';
import '../utils/app_error.dart';

/// The trades that are still in the database, and the record that also covers the
/// deleted ones.
typedef Results<T> = ({List<T> trades, List<RecordEntry> record});

typedef HomeData = ({
  List<TradeSignal> signals,
  MarketSentiment? sentiment,
  List<RecordEntry> record,
});

typedef AnalyticsData = ({
  List<RecordEntry> record,
  Results<NewListingShort> shorts,
});

class SupabaseService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Wraps any Supabase / network call and maps exceptions to typed [AppError]s.
  static Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw NetworkError(),
      );
    } on NetworkError {
      rethrow;
    } on AuthError {
      rethrow;
    } on AppError {
      rethrow;
    } on AuthException {
      throw const AuthError();
    } on PostgrestException catch (e) {
      // Map common Supabase PG error codes to friendly messages
      final msg = switch (e.code) {
        '42P01' => 'Table not found. Run the Supabase setup SQL.',
        // Undefined column: app schema is newer than database schema.
        '42703' => 'Database is missing a column the app expects. Apply the '
            'latest schema SQL for this table.',
        '23505' => 'Duplicate entry. This record already exists.',
        '42501' => 'Permission denied. Check Row Level Security policies.',
        _       => e.message,
      };
      throw ServerError(msg, code: e.code);
    } on TypeError catch (e) {
      // Schema mismatch must stay DataError rather than matching network fallbacks.
      throw DataError('Unexpected data shape: $e');
    } catch (e) {
      // Only treat it as a network failure when the exception TYPE says so.
      // Matching on message text alone produced false positives.
      if (e is SocketException || e is TimeoutException) {
        throw const NetworkError();
      }
      final s = e.toString().toLowerCase();
      if (s.contains('socket') || s.contains('failed host lookup') ||
          s.contains('connection refused') ||
          s.contains('connection closed') ||
          s.contains('no address associated')) {
        throw const NetworkError();
      }
      throw AppError(e.toString());
    }
  }

  /// Signals from the last 1 year (365 days), newest first.
  static Future<List<TradeSignal>> fetchSignals() => _guard(() async {
        final cutoff = DateTime.now()
            .subtract(const Duration(days: 365))
            .toIso8601String();
        final data = await _db
            .from('trade_signals')
            .select()
            .gte('timestamp', cutoff)
            .order('timestamp', ascending: false);
        return data
            .map<TradeSignal>((e) => TradeSignal.fromJson(e))
            .toList();
      });

  /// BTC/ETH option signals from the last 1 year, newest first.
  static Future<List<CryptoOptionSignal>> fetchCryptoOptionSignals() =>
      _guard(() async {
        final cutoff = DateTime.now()
            .subtract(const Duration(days: 365))
            .toIso8601String();
        final data = await _db
            .from('crypto_option_signals')
            .select()
            .gte('timestamp', cutoff)
            .order('timestamp', ascending: false);
        return data
            .map<CryptoOptionSignal>((e) => CryptoOptionSignal.fromJson(e))
            .toList();
      });

  /// "Short new listing" signals from the last 1 year, newest first.
  /// Replaces fetchStockSignals() — US stock signals were deprecated.
  static Future<List<NewListingShort>> _fetchNewListingShorts() =>
      _guard(() async {
        final cutoff = DateTime.now()
            .subtract(const Duration(days: 365))
            .toIso8601String();
        final data = await _db
            .from('new_listing_shorts')
            .select()
            .gte('timestamp', cutoff)
            .order('timestamp', ascending: false);
        return data
            .map<NewListingShort>((e) => NewListingShort.fromJson(e))
            .toList();
      });

  /// Most recent market sentiment row.
  static Future<MarketSentiment?> fetchLatestSentiment() => _guard(() async {
        final data = await _db
            .from('market_sentiment')
            .select()
            .order('date', ascending: false)
            .limit(1)
            .maybeSingle();
        if (data == null) return null;
        return MarketSentiment.fromJson(data);
      });

  /// The months the backend added up. They stay when the trades are deleted.
  static Future<List<RecordEntry>> _fetchStored(String market) =>
      _guard(() async {
        final rows =
            await _db.from('monthly_summary').select().eq('market', market);
        return [for (final row in rows) ...storedEntries(row)];
      });

  // These loaders use Future.wait, not `(a, b).wait`, which wraps the typed error in
  // a ParallelWaitError and turned "no connection" into "something went wrong".

  static Future<Results<T>> _withRecord<T>(Future<List<T>> trades, String market,
      RecordEntry Function(T trade) toEntry) async {
    final stored = _fetchStored(market);
    await Future.wait([trades, stored]);
    return (
      trades: await trades,
      record: trackRecord(await stored, (await trades).map(toEntry).toList()),
    );
  }

  static Future<Results<TradeSignal>> fetchResults() =>
      _withRecord(fetchSignals(), 'crypto', signalEntry);

  static Future<Results<NewListingShort>> fetchShortResults() =>
      _withRecord(_fetchNewListingShorts(), 'new_shorts', shortEntry);

  static Future<HomeData> fetchHome() async {
    final results = fetchResults();
    final sentiment = fetchLatestSentiment();
    await Future.wait([results, sentiment]);
    final (:trades, :record) = await results;
    return (signals: trades, sentiment: await sentiment, record: record);
  }

  static Future<AnalyticsData> fetchAnalytics() async {
    final results = fetchResults();
    final shorts = fetchShortResults();
    await Future.wait([results, shorts]);
    return (record: (await results).record, shorts: await shorts);
  }
}
