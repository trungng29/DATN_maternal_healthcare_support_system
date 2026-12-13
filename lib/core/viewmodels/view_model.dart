import 'package:flutter/foundation.dart';

import '../errors/api_exception.dart';

/// Invalidates async work when a feature is reset, logged out, or disposed.
abstract class ViewModel extends ChangeNotifier {
  int revision = 0;
  bool disposed = false;
  bool current(int captured) => !disposed && captured == revision;
  void emit() {
    if (!disposed) notifyListeners();
  }

  void reset() {
    revision++;
  }

  @override
  void dispose() {
    disposed = true;
    revision++;
    super.dispose();
  }
}

String errorMessage(Object error) => error is ApiException
    ? error.message
    : 'Không thể tải dữ liệu. Vui lòng thử lại.';
