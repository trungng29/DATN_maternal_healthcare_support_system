import 'dart:async';

import 'package:flutter/material.dart';

final appRouteObserver = RouteObserver<ModalRoute<dynamic>>();

/// Refreshes only the visible route, without changing its scroll position/layout.
class AutoRefresh extends StatefulWidget {
  const AutoRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.changes,
    this.refreshKey,
    this.interval = const Duration(seconds: 15),
    this.enabled = true,
  });
  final Widget child;
  final Future<void> Function() onRefresh;
  final Listenable? changes;
  final Object? refreshKey;
  final Duration interval;
  final bool enabled;
  @override
  State<AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends State<AutoRefresh>
    with WidgetsBindingObserver, RouteAware {
  Timer? _timer;
  ModalRoute<dynamic>? _route;
  bool _foreground = true;
  bool _running = false;
  bool _again = false;
  bool _scheduled = false;
  bool get _visible =>
      mounted && widget.enabled && _foreground && (_route?.isCurrent ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    widget.changes?.addListener(_request);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route == route) return;
    appRouteObserver.unsubscribe(this);
    _route = route;
    if (route != null) appRouteObserver.subscribe(this, route);
    _scheduleTimer();
  }

  @override
  void didUpdateWidget(AutoRefresh oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.changes != oldWidget.changes) {
      oldWidget.changes?.removeListener(_request);
      widget.changes?.addListener(_request);
    }
    if (widget.refreshKey != oldWidget.refreshKey) _request();
    if (widget.enabled != oldWidget.enabled) {
      _scheduleTimer();
      if (widget.enabled) _request();
    }
  }

  void _scheduleTimer() {
    _timer?.cancel();
    if (_visible) _timer = Timer.periodic(widget.interval, (_) => _request());
  }

  void _request() {
    if (!_visible || _scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      if (_visible) unawaited(_refresh());
    });
  }

  Future<void> _refresh() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await widget.onRefresh();
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        _request();
      }
    }
  }

  @override
  void didPush() {
    _scheduleTimer();
    _request();
  }

  @override
  void didPushNext() {
    _timer?.cancel();
  }

  @override
  void didPopNext() {
    _scheduleTimer();
    _request();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _scheduleTimer();
    if (_foreground) _request();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.changes?.removeListener(_request);
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
