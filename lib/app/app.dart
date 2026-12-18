import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

import 'package:maternal_health_care/features/auth/views/login_screen.dart';
import 'package:maternal_health_care/app/views/main_tabs.dart';
import 'package:maternal_health_care/flow_screens.dart';

import '../core/widgets/auto_refresh.dart';
import '../features/queue/views/queue_screen.dart';
import '../features/home/views/home_screen.dart' show HomeCardVisibility;
import '../core/config/app_brand.dart';

class MaternalHealthCareApp extends StatefulWidget {
  const MaternalHealthCareApp({super.key, this.store});
  final AppStore? store;
  @override
  State<MaternalHealthCareApp> createState() => _MaternalHealthCareAppState();
}

class _MaternalHealthCareAppState extends State<MaternalHealthCareApp>
    with WidgetsBindingObserver {
  late final AppStore store;
  @override
  void initState() {
    super.initState();
    store = widget.store ?? AppStore();
    WidgetsBinding.instance.addObserver(this);
    store.setForeground(
      WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    unawaited(store.initialize());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    store.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppBrand.name,
    locale: const Locale('vi', 'VN'),
    supportedLocales: const [Locale('vi', 'VN')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        // Replacing this Navigator removes every private route on logout/expiry.
        return _SessionNavigator(
          store: store,
          key: ValueKey(
            '${store.user?.id ?? 'anonymous'}:${store.phase == SessionPhase.ready}',
          ),
          pages: [
            MaterialPage<void>(
              child: switch (store.phase) {
                SessionPhase.restoring ||
                SessionPhase.loadingProfile => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
                SessionPhase.signedOut => LoginScreen(store: store),
                SessionPhase.needsProfile => EditProfileScreen(
                  store: store,
                  onboarding: true,
                ),
                SessionPhase.ready => MainTabs(store: store),
                SessionPhase.profileError => Scaffold(
                  body: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Chưa tải được hồ sơ',
                              style: AppText.pageTitle,
                            ),
                            const SizedBox(height: 18),
                            ErrorCard(
                              store.profileError ?? 'Vui lòng thử lại.',
                              onRetry: store.retryProfile,
                            ),
                            TextButton(
                              onPressed: store.logout,
                              child: const Text('Đăng xuất'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              },
            ),
          ],
        );
      },
    ),
  );
}

// A session key discards private routes on logout. Android Back must reach
// this inner navigator before the system closes the root activity.
class _SessionNavigator extends StatefulWidget {
  const _SessionNavigator({
    super.key,
    required this.store,
    required this.pages,
  });
  final AppStore store;
  final List<Page<dynamic>> pages;
  @override
  State<_SessionNavigator> createState() => _SessionNavigatorState();
}

class _SessionNavigatorState extends State<_SessionNavigator> {
  final key = GlobalKey<NavigatorState>();
  String? dismissed;
  bool homeCardVisible = false;
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final ticket = store.queue?.activeTicket;
    final stamp = '${ticket?.id}:${ticket?.version}:${ticket?.calledAt}';
    final navigator = NavigatorPopHandler<Object?>(
      onPopWithResult: (result) {
        key.currentState?.maybePop(result);
      },
      child: Navigator(
        key: key,
        observers: [appRouteObserver],
        pages: widget.pages,
        onDidRemovePage: (_) {},
      ),
    );

    if (store.phase != SessionPhase.ready) return navigator;
    // Keep the active ticket fresh even when a nested route covers the tabs.
    return AutoRefresh(
      changes: store.liveUpdates,
      onRefresh: () => store.queueVm.refresh(background: true),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<HomeCardVisibility>(
            onNotification: (event) {
              if (homeCardVisible != event.visible) {
                setState(() => homeCardVisible = event.visible);
              }
              return true;
            },
            child: navigator,
          ),
          if (!homeCardVisible &&
              ticket != null &&
              ticket.state == 'TICKET_STATE_CALLED' &&
              dismissed != stamp)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Material(
                  elevation: 6,
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Semantics(
                    liveRegion: true,
                    child: ListTile(
                      textColor: Colors.white,
                      iconColor: Colors.white,
                      leading: const Icon(Icons.campaign_outlined),
                      title: Text(
                        'Đến lượt của bạn · ${ticket.code}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        ticket.room == 'Chưa phân phòng'
                            ? 'Xem thông tin lượt khám'
                            : 'Mời bạn đến ${ticket.room} · Xem lượt khám',
                      ),
                      onTap: () {
                        setState(() => dismissed = stamp);
                        key.currentState?.push(
                          MaterialPageRoute<void>(
                            builder: (_) => QueueScreen(
                              store: store,
                              resourceId: ticket.id,
                            ),
                          ),
                        );
                      },
                      trailing: IconButton(
                        tooltip: 'Đóng thông báo gọi số',
                        onPressed: () => setState(() => dismissed = stamp),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
