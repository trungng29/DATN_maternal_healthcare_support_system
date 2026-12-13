import '../../../core/viewmodels/view_model.dart';
import '../models/app_notice.dart';
import '../repositories/notification_repository.dart';

class NotificationsViewModel extends ViewModel {
  NotificationsViewModel(this.repository);
  final NotificationRepository repository;
  List<AppNotice> items = [];
  int unreadCount = 0;
  int page = 0;
  int total = 0;
  int pageSize = 20;
  bool loading = false;
  bool loadingMore = false;
  bool updating = false;
  String? error;
  int _request = 0;
  bool get hasMore => page * pageSize < total;
  bool _refreshing = false;
  Future<void> load({bool more = false, bool background = false}) async {
    if (background && (loading || loadingMore || updating || _refreshing)) {
      return;
    }
    if (more && (loading || loadingMore || !hasMore)) return;
    final captured = revision;
    final request = ++_request;
    final requestedPage = more ? page + 1 : 1;
    _refreshing = background;
    if (more) {
      loadingMore = true;
    } else if (!background) {
      loading = true;
      loadingMore = false;
    }
    if (!background) {
      error = null;
      emit();
    }
    try {
      var result = await repository.list(page: requestedPage);
      if (!current(captured) || request != _request) return;
      final collected = [...result.items];
      final targetPage = background ? page : requestedPage;
      for (
        var next = requestedPage + 1;
        next <= targetPage && result.page * result.pageSize < result.total;
        next++
      ) {
        result = await repository.list(page: next);
        if (!current(captured) || request != _request) return;
        collected.addAll(result.items);
      }
      final unread = await repository.unreadCount();
      if (!current(captured) || request != _request) return;
      items = {
        for (final item in [...(more ? items : <AppNotice>[]), ...collected])
          item.id: item,
      }.values.toList();
      page = result.page;
      total = result.total;
      pageSize = result.pageSize;
      unreadCount = unread;
      error = null;
    } catch (exception) {
      if (current(captured) && request == _request) {
        error = errorMessage(exception);
      }
    } finally {
      if (current(captured) && request == _request) {
        loading = false;
        loadingMore = false;
        _refreshing = false;
        emit();
      }
    }
  }

  Future<bool> markRead(String? id) async {
    if (updating) return false;
    final captured = revision;
    updating = true;
    error = null;
    emit();
    try {
      if (id == null) {
        await repository.readAll();
      } else {
        await repository.read(id);
      }
      if (!current(captured)) return false;
      // Reload canonical readAt and unread count; no fabricated read timestamps.
      await load();
      return true;
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
      return false;
    } finally {
      if (current(captured)) {
        updating = false;
        emit();
      }
    }
  }

  @override
  void reset() {
    super.reset();
    items = [];
    unreadCount = 0;
    page = 0;
    total = 0;
    loading = false;
    loadingMore = false;
    updating = false;
    error = null;
    _refreshing = false;
    emit();
  }
}
