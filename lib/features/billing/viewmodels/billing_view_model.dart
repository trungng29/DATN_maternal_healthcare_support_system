import '../../../core/viewmodels/view_model.dart';
import '../models/invoice.dart';
import '../repositories/billing_repository.dart';

class BillingViewModel extends ViewModel {
  BillingViewModel(this.repository, {this.appointmentId});
  final String? appointmentId;
  DateTime? _lastSummary;
  void invalidateSummary() {
    _lastSummary = null;
  }

  final BillingRepository repository;
  List<Invoice> items = [];
  bool loading = false;
  bool loadingMore = false;
  String? status;
  String? cursor;
  String? error;
  int _request = 0;
  Invoice? outstandingInvoice;
  Map<String, Invoice> summaryById = const {};
  bool summaryLoading = false;
  String? summaryError;
  int? unpaidCount;
  int? outstandingTotal;
  int _summaryRequest = 0;
  int _pages = 1;
  bool _refreshing = false;
  bool _summaryRefreshing = false;
  Future<void> selectStatus(String? value) async {
    status = value;
    await load();
  }

  Future<void> load({bool more = false, bool background = false}) async {
    if (background && (loading || loadingMore || _refreshing)) return;
    if (more && (loading || loadingMore || cursor == null)) return;
    final captured = revision;
    final request = ++_request;
    final previous = more ? cursor : null;
    _refreshing = background;
    if (more) {
      loadingMore = true;
    } else if (!background) {
      loading = true;
      loadingMore = false;
      items = [];
      cursor = null;
      _pages = 1;
    }
    if (!background) {
      error = null;
      emit();
    }
    try {
      final collected = <Invoice>[];
      final seen = <String>{};
      var next = previous;
      var pages = 0;
      do {
        final result = await repository.list(
          status: status,
          cursor: next,
          appointmentId: appointmentId,
        );
        if (!current(captured) || request != _request) return;
        collected.addAll(
          result.items.where(
            (i) => appointmentId == null || i.appointmentId == appointmentId,
          ),
        );
        next = result.nextCursor;
        pages++;
        if (next != null && !seen.add(next)) {
          throw StateError('Repeated invoice cursor');
        }
      } while (background && pages < _pages && next != null);
      items = {
        for (final item in [...(more ? items : <Invoice>[]), ...collected])
          item.id: item,
      }.values.toList();
      cursor = next;
      _pages = more ? _pages + pages : pages;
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

  /// The API has no summary endpoint. Traverse every page before showing totals.
  Future<void> loadSummary({bool background = false}) async {
    if (_summaryRefreshing || appointmentId != null) return;
    if (background &&
        _lastSummary != null &&
        DateTime.now().difference(_lastSummary!) < const Duration(minutes: 2)) {
      return;
    }
    final captured = revision;
    final request = ++_summaryRequest;
    _summaryRefreshing = true;
    summaryLoading = !background || unpaidCount == null;
    if (!background) {
      summaryError = null;
      emit();
    }
    try {
      String? next;
      final seen = <String>{};
      final invoices = <String, Invoice>{};
      do {
        final page = await repository.list(cursor: next, limit: 100);
        if (!current(captured) || request != _summaryRequest) return;
        for (final invoice in page.items) {
          invoices[invoice.id] = invoice;
        }
        next = page.nextCursor;
        if (next != null && !seen.add(next)) {
          throw StateError('Repeated invoice cursor');
        }
      } while (next != null);
      final unpaid = invoices.values
          .where((invoice) => invoice.canPreviewPayment)
          .toList();
      _lastSummary = DateTime.now();
      summaryById = invoices;
      unpaidCount = unpaid.length;
      outstandingTotal = unpaid.fold(
        0,
        (sum, invoice) => sum! + invoice.balance,
      );
      outstandingInvoice = unpaid.firstOrNull;
      summaryError = null;
    } catch (exception) {
      if (current(captured)) summaryError = errorMessage(exception);
    } finally {
      if (current(captured)) {
        summaryLoading = false;
        _summaryRefreshing = false;
        emit();
      }
    }
  }

  @override
  void reset() {
    super.reset();
    _lastSummary = null;
    items = [];
    loading = false;
    loadingMore = false;
    status = null;
    cursor = null;
    error = null;
    outstandingInvoice = null;
    summaryById = const {};
    summaryLoading = false;
    summaryError = null;
    unpaidCount = null;
    outstandingTotal = null;
    _pages = 1;
    _refreshing = false;
    _summaryRefreshing = false;
    emit();
  }
}

class InvoiceDetailViewModel extends ViewModel {
  InvoiceDetailViewModel(this.repository, this.id);
  final BillingRepository repository;
  final String id;
  Invoice? item;
  bool loading = true;
  String? error;
  bool _refreshing = false;
  Future<void> load({bool background = false}) async {
    if (background && _refreshing) return;
    final captured = ++revision;
    _refreshing = true;
    if (!background) {
      loading = true;
      error = null;
      emit();
    }
    try {
      final invoice = await repository.detail(id);
      if (current(captured)) {
        item = invoice;
        error = null;
      }
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
    } finally {
      if (current(captured)) {
        loading = false;
        _refreshing = false;
        emit();
      }
    }
  }
}
