import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/main.dart' show MaternalHealthCareApp;

import 'home_scenarios.dart';

/// QA only. Each 80 dp of the left gutter selects a different API fixture.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final fixtures = HomeScenarios();
  final store = AppStore(api: fixtures.fake.api, enablePush: false);
  runApp(
    Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (event.position.dx >= 12 || store.patient == null) return;
        final index = (event.position.dy - 30) ~/ 80;
        if (index >= 0 && index < HomeScenario.values.length) {
          unawaited(fixtures.change(store, HomeScenario.values[index]));
        }
      },
      child: MaternalHealthCareApp(store: store),
    ),
  );
}
