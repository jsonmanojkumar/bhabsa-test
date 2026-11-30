import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../storefront/store_api.dart';
import 'app_update_dialog.dart';
import 'emergency_alert_popup.dart';

class StorefrontAlertHost extends StatefulWidget {
  const StorefrontAlertHost({
    super.key,
    required this.api,
    required this.navigatorKey,
    required this.child,
  });

  final StoreApi api;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<StorefrontAlertHost> createState() => _StorefrontAlertHostState();
}

class _StorefrontAlertHostState extends State<StorefrontAlertHost>
    with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 20);
  late final Timer _timer;
  late final Future<String?> _version = _installedVersion();
  Json _settings = {};
  String? _currentVersion;
  bool _loading = false;
  DialogRoute<void>? _dialog;
  (String, String)? _active;
  final _dismissed = <String, String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _timer = Timer.periodic(_interval, (_) => _refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<String?> _installedVersion() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      return null;
    }
  }

  String get _platform => kIsWeb
      ? 'web'
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'android',
          TargetPlatform.iOS => 'ios',
          _ => 'desktop',
        };

  Future<void> _refresh() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!mounted ||
        _loading ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    _loading = true;
    try {
      final settings = object(await widget.api.request('/store/home-alerts',
          query: {'platform': _platform}).timeout(const Duration(seconds: 8)));
      if (!mounted) return;
      _settings = settings;
      _reconcile();
      _currentVersion ??= await _version;
      if (mounted) _reconcile();
    } catch (_) {
      // Keep confirmed settings during an outage, while still expiring notices.
      if (mounted) _reconcile();
    } finally {
      _loading = false;
    }
  }

  String? _signature(Json notice) {
    if (notice['enabled'] != true) return null;
    return jsonEncode([
      for (final key in const [
        'revision',
        'mode',
        'severity',
        'actionUrl',
        'dismissLabel',
        'title',
        'message',
        'actionLabel',
        'latestVersion',
        'minimumVersion',
        'androidUrl',
        'iosUrl',
        'webUrl',
      ])
        field(notice, key),
    ]);
  }

  void _reconcile() {
    final navigator = widget.navigatorKey.currentState;
    final context = navigator?.overlay?.context;
    if (navigator == null || context == null) return;

    final emergency = object(_settings['emergency']);
    final update = object(_settings['update']);
    final version = _currentVersion;
    final platforms = emergency['platforms'];
    final start = DateTime.tryParse(field(emergency, 'startsAt'));
    final end = DateTime.tryParse(field(emergency, 'endsAt'));
    final now = DateTime.now();
    final showEmergency = (platforms is! List ||
            platforms.isEmpty ||
            platforms.contains(_platform)) &&
        (start == null || !start.isAfter(now)) &&
        (end == null || end.isAfter(now));
    final emergencyKey = showEmergency ? _signature(emergency) : null;
    final updateKey = _signature(update);
    if (_dismissed['emergency'] != emergencyKey) _dismissed.remove('emergency');
    if (_dismissed['update'] != updateKey) _dismissed.remove('update');

    final emergencyPending =
        emergencyKey != null && _dismissed['emergency'] != emergencyKey;
    final updatePending = updateKey != null &&
        _dismissed['update'] != updateKey &&
        version != null &&
        AppUpdateDialog.isAvailable(update, version);
    final required =
        updatePending && AppUpdateDialog.isRequired(update, version);
    final next = required
        ? ('update', updateKey)
        : emergencyPending
            ? ('emergency', emergencyKey)
            : updatePending
                ? ('update', updateKey)
                : null;

    if (_active == next) return;
    final previous = _dialog;
    _dialog = null;
    _active = next;
    if (previous != null && previous.isActive) navigator.removeRoute(previous);
    if (next == null) return;

    final (kind, signature) = next;
    final route = kind == 'emergency'
        ? emergencyAlertRoute(context, emergency)
        : AppUpdateDialog.route(context, update, version!);
    _dialog = route;
    unawaited(navigator.push(route).then((_) {
      if (!mounted || _dialog != route) return;
      _dismissed[kind] = signature;
      _dialog = null;
      _active = null;
      _reconcile();
    }));
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
