import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/transaction.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class TransactionState {
  final List<Transaction> transactions;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;

  const TransactionState({
    this.transactions = const [],
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 0,
    this.hasMore = true,
  });

  TransactionState copyWith({
    List<Transaction>? transactions,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
  }) {
    return TransactionState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class TransactionNotifier extends Notifier<TransactionState> {
  late final SupabaseService _supabaseService;
  String? _loadedCompanyId;
  TransactionState? _lastState;

  @override
  TransactionState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);

    final selectedCompanyId = ref.watch(selectedCompanyIdProvider);
    final authCompanyId = ref.watch(authProvider).profile?.companyId;
    final companyId = selectedCompanyId ?? authCompanyId ?? '';

    if (companyId.isEmpty) {
      _loadedCompanyId = null;
      _lastState = null;
      return const TransactionState();
    }
    if (_loadedCompanyId != companyId) {
      _loadedCompanyId = companyId;
      _lastState = null;
      Future.microtask(() => loadTransactions(companyId));
      return const TransactionState(isLoading: true);
    }
    return _lastState ?? const TransactionState();
  }

  @override
  set state(TransactionState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  Future<void> loadTransactions(String companyId, {int page = 0, bool append = false, int pageSize = 25}) async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _supabaseService.getTransactions(companyId: companyId, page: page, pageSize: pageSize);
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final combined = append ? [...state.transactions, ...list] : list;
      state = TransactionState(
        transactions: combined,
        isLoading: false,
        currentPage: page,
        hasMore: list.length >= pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> createTransaction({
    required String leadId,
    required String propertyId,
    String? buyerId,
    String? partnerId,
    String? assignedAgentId,
    required double agreedPrice,
    double depositAmount = 0.0,
    String? notes,
  }) async {
    final companyId = ref.read(authProvider).profile?.companyId;
    if (companyId == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Company ID missing.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      final data = {
        'company_id': companyId,
        'lead_id': leadId,
        'property_id': propertyId,
        'buyer_id': buyerId,
        'partner_id': partnerId,
        'assigned_agent_id': assignedAgentId,
        'status': TransactionStatus.offerMade.value,
        'agreed_price': agreedPrice,
        'deposit_amount': depositAmount,
        'total_paid': depositAmount,
        'balance_due': agreedPrice - depositAmount,
        'offer_date': DateTime.now().toIso8601String(),
        'notes': notes,
        'payments': [],
      };

      final insertedRaw = await _supabaseService.insert('transactions', data);
      final inserted = Transaction.fromJson(insertedRaw);

      final current = List<Transaction>.from(state.transactions)..insert(0, inserted);
      state = TransactionState(transactions: current, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateTransaction({
    required String id,
    TransactionStatus? status,
    double? agreedPrice,
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final existing = state.transactions.firstWhere((t) => t.id == id);
      final newPrice = agreedPrice ?? existing.agreedPrice;
      final newBalance = newPrice - existing.totalPaid;

      final updateData = {
        if (status != null) 'status': status.value,
        'agreed_price': ?agreedPrice,
        'balance_due': newBalance,
        'notes': ?notes,
        if (status == TransactionStatus.offerAccepted && existing.acceptanceDate == null)
          'acceptance_date': DateTime.now().toIso8601String(),
        if (status == TransactionStatus.completed && existing.completionDate == null)
          'completion_date': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRaw = await _supabaseService.update('transactions', id, updateData);
      final updated = Transaction.fromJson(updatedRaw);

      final list = state.transactions.map((t) => t.id == id ? updated : t).toList();
      state = TransactionState(transactions: list, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> addPayment({
    required String transactionId,
    required double amount,
    required String paymentMethod,
    String? reference,
    String? receiptUrl,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final existing = state.transactions.firstWhere((t) => t.id == transactionId);
      final profile = ref.read(authProvider).profile;

      final payment = PaymentRecord(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        transactionId: transactionId,
        amount: amount,
        paymentMethod: paymentMethod,
        reference: reference,
        paymentDate: DateTime.now(),
        verifiedBy: profile?.fullName ?? profile?.email,
        receiptUrl: receiptUrl,
      );

      final newPayments = [...existing.payments, payment];
      final newTotalPaid = existing.totalPaid + amount;
      final newBalanceDue = existing.agreedPrice - newTotalPaid;
      final newStatus = newBalanceDue <= 0 ? TransactionStatus.completed : TransactionStatus.depositPaid;

      final updateData = {
        'total_paid': newTotalPaid,
        'balance_due': newBalanceDue > 0 ? newBalanceDue : 0.0,
        'status': newStatus.value,
        'payments': newPayments.map((p) => p.toJson()).toList(),
        if (newStatus == TransactionStatus.completed && existing.completionDate == null)
          'completion_date': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRaw = await _supabaseService.update('transactions', transactionId, updateData);
      final updated = Transaction.fromJson(updatedRaw);

      final list = state.transactions.map((t) => t.id == transactionId ? updated : t).toList();
      state = TransactionState(transactions: list, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final transactionProvider = NotifierProvider<TransactionNotifier, TransactionState>(() {
  return TransactionNotifier();
});
