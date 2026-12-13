import 'dart:async';

import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';

import 'package:maternal_health_care/features/auth/views/login_screen.dart';
import 'package:maternal_health_care/app/views/main_tabs.dart';
import 'package:maternal_health_care/flow_screens.dart';

import '../core/widgets/auto_refresh.dart';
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
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        // Replacing this Navigator removes every private route on logout/expiry.
        return Navigator(
          observers: [appRouteObserver],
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
          onDidRemovePage: (_) {},
        );
      },
    ),
  );
}
