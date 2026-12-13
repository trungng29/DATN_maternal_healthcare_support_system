// Compatibility exports for existing clients/tests; implementation is feature-first MVVM.
export 'models.dart';
export 'app/viewmodels/app_view_model.dart';
export 'features/auth/viewmodels/session_view_model.dart' show SessionPhase;
import 'app/viewmodels/app_view_model.dart';

typedef AppStore = AppViewModel;
