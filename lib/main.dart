import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/app/app.dart';
import 'package:maternal_health_care/design.dart';

export 'app/app.dart';
export 'features/auth/views/login_screen.dart';
export 'app/views/main_tabs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(MaternalHealthCareApp(store: AppStore()));
  } catch (_) {
    runApp(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Cấu hình kết nối máy chủ chưa hợp lệ. Vui lòng liên hệ đơn vị cung cấp ứng dụng.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
