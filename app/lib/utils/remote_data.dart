import 'package:flutter/widgets.dart';
import '../widgets/error_view.dart';

/// Loading behaviour shared by the data tabs: fetch on open, keep the old data
/// on screen while a refresh runs, and refresh when the user returns to the app.
mixin RemoteData<W extends StatefulWidget, D> on State<W> {
  D? data;
  Object? error;
  DateTime? _loadedAt;
  late final AppLifecycleListener _lifecycle;

  Future<D> fetch();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshIfStale);
    refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  // Resume also fires after permission dialogs and quick app switches.
  void _refreshIfStale() {
    final at = _loadedAt;
    if (at == null || DateTime.now().difference(at) > const Duration(minutes: 1)) {
      refresh();
    }
  }

  Future<void> refresh() async {
    // Retrying from an error page: show the loading state again.
    if (error != null) setState(() => error = null);
    try {
      final fresh = await fetch();
      if (!mounted) return;
      setState(() {
        data = fresh;
        _loadedAt = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      if (data == null) {
        setState(() => error = e);
      } else {
        // Old numbers beat an error page: keep them and say what happened.
        showErrorSnack(context, e);
      }
    }
  }
}
