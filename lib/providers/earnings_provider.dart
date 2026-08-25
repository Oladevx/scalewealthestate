import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

class EarningsState {
  final List<Commission> commissions;
  final List<Transaction> transactions;
  final double runningBalance;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;

  const EarningsState({
    this.commissions = const [],
    this.transactions = const [],
    this.runningBalance = 0.0,
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 0,
    this.hasMore = true,
  });

  EarningsState copyWith({
    List<Commission>? commissions,
    List<Transaction>? transactions,
    double? runningBalance,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
  }) {
    return EarningsState(
      commissions: commissions ?? this.commissions,
      transactions: transactions ?? this.transactions,
      runningBalance: runningBalance ?? this.runningBalance,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class EarningsNotifier extends Notifier<EarningsState> {
  late final SupabaseService _supabaseService;
  String? _loadedProfileId;
  EarningsState? _lastState;

  @override
  EarningsState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    
    final authState = ref.watch(authProvider);
    final profile = authState.profile;

    if (profile != null) {
      if (_loadedProfileId != profile.id) {
        _loadedProfileId = profile.id;
        _lastState = null;
        Future.microtask(() => loadEarnings());
        return const EarningsState(isLoading: true);
      }
      return _lastState ?? const EarningsState();
    } else {
      _loadedProfileId = null;
      _lastState = null;
      return const EarningsState();
    }
  }

  @override
  set state(EarningsState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  /// Loads earnings, commissions, transactions, and wallet balance with pagination.
  Future<void> loadEarnings({int page = 0, bool append = false, int pageSize = 25}) async {
    final profile = ref.read(authProvider).profile;
    if (profile == null) return;

    state = state.copyWith(isLoading: true);
    try {
      List<Commission> comms;
      List<Transaction> txs;
      double balance = 0.0;

      if (profile.role == UserRole.partner) {
        comms = await _supabaseService.getCommissions(
          companyId: profile.companyId,
          partnerId: profile.id,
          page: page,
          pageSize: pageSize,
        );
        txs = await _supabaseService.getTransactions(
          companyId: profile.companyId,
          partnerId: profile.id,
          page: page,
          pageSize: pageSize,
        );
        balance = await _supabaseService.getPartnerBalance(profile.id);
      } else {
        comms = await _supabaseService.getCommissions(
          companyId: profile.companyId,
          page: page,
          pageSize: pageSize,
        );
        txs = await _supabaseService.getTransactions(
          companyId: profile.companyId,
          page: page,
          pageSize: pageSize,
        );
      }

      comms.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      txs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final combinedComms = append ? [...state.commissions, ...comms] : comms;
      final combinedTxs = append ? [...state.transactions, ...txs] : txs;

      state = EarningsState(
        commissions: combinedComms,
        transactions: combinedTxs,
        runningBalance: balance,
        isLoading: false,
        currentPage: page,
        hasMore: comms.length >= pageSize || txs.length >= pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadInitial() async {
    await loadEarnings(page: 0, append: false);
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading) return;
    await loadEarnings(page: state.currentPage + 1, append: true);
  }

  /// Closes a lead and auto-provisions a pending commission record.
  Future<bool> closeLeadWithCommission({
    required String leadId,
    required double salePrice,
    required double commissionAmount,
    required String propertyId,
    required String partnerId,
    double? commissionRate,
  }) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Admin profile not found.');
      return false;
    }

    if (salePrice <= 0) {
      state = state.copyWith(errorMessage: 'Sale price must be greater than zero.');
      return false;
    }
    if (commissionAmount <= 0) {
      state = state.copyWith(errorMessage: 'Commission amount must be greater than zero.');
      return false;
    }
    if (commissionRate != null && commissionRate < 0) {
      state = state.copyWith(errorMessage: 'Commission rate cannot be negative.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      // 1. Create commission record (starts as 'pending')
      final Map<String, dynamic> commInsert = {
        'company_id': authProfile.companyId,
        'lead_id': leadId,
        'partner_id': partnerId,
        'property_id': propertyId,
        'sale_price': salePrice,
        'commission_rate': commissionRate,
        'commission_amount': commissionAmount,
        'status': CommissionStatus.pending.value,
      };

      await _supabaseService.createCommission(commInsert);

      // 2. Transition lead stage to closed
      await ref.read(leadProvider.notifier).updateStage(leadId, LeadStage.closed);

      // Reload local logs
      await loadEarnings();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Approves a commission payout (Admin only).
  /// Atomic + idempotent: the DB RPC flips the commission status and inserts
  /// the wallet credit in a single transaction — retries can never double-pay.
  Future<bool> approvePayout(String commissionId) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Admin profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      // Fetch fresh commission data from the DB (never trust the local cache for money)
      final commRow = await _supabaseService.getById('commissions', commissionId);
      if (commRow == null) {
        state = state.copyWith(isLoading: false, errorMessage: 'Commission record not found.');
        return false;
      }

      // Resolve property details for transaction description
      final property = ref.read(propertyProvider).properties.cast<Property?>().firstWhere(
            (p) => p?.id == commRow['property_id'] as String?,
            orElse: () => null,
          );
      final propTitle = property?.title ?? 'Referred Property';

      final result = await _supabaseService.rpc<Map<String, dynamic>>(
        'approve_commission_payout',
        {
          'p_commission_id': commissionId,
          'p_property_title': propTitle,
        },
      );

      if (result != null && result['success'] != true) {
        state = state.copyWith(isLoading: false, errorMessage: result['message'] as String? ?? 'Payout approval failed.');
        return false;
      }

      // Reload local ledger
      await loadEarnings();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Disputes a payout (Admin only).
  Future<bool> disputePayout(String commissionId) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Admin profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      await _supabaseService.updateCommissionStatus(
        commissionId,
        CommissionStatus.disputed,
      );
      // Reload
      await loadEarnings();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Updates partner bank details.
  Future<bool> updateBankDetails({
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Partner profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      await _supabaseService.updateProfileBankDetails(
        authProfile.id,
        bankName: bankName,
        accountNumber: accountNumber,
        accountName: accountName,
      );

      // Force refresh of the authProvider profile state
      await ref.read(authProvider.notifier).refreshProfile();

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Request withdrawal (Partner only).
  Future<bool> requestWithdrawal({
    required double amount,
  }) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Partner profile not found.');
      return false;
    }

    if (amount <= 0) {
      state = state.copyWith(errorMessage: 'Withdrawal amount must be greater than zero.');
      return false;
    }

    if (amount > state.runningBalance) {
      state = state.copyWith(errorMessage: 'Insufficient withdrawable balance.');
      return false;
    }

    if (authProfile.bankName == null ||
        authProfile.accountNumber == null ||
        authProfile.accountName == null) {
      state = state.copyWith(errorMessage: 'Please configure your bank details before requesting a withdrawal.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      // Server-side RPC enforces the balance check inside the DB, so
      // concurrent withdrawal requests can never overdraw the wallet.
      final result = await _supabaseService.rpc<Map<String, dynamic>>(
        'request_withdrawal',
        {'p_amount': amount},
      );

      if (result != null && result['success'] != true) {
        state = state.copyWith(isLoading: false, errorMessage: result['message'] as String? ?? 'Withdrawal request failed.');
        return false;
      }

      // Reload
      await loadEarnings();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Process withdrawal request (Admin only - approve or reject).
  Future<bool> resolveWithdrawalRequest(String transactionId, TransactionStatus status) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Admin profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      await _supabaseService.updateTransactionStatus(transactionId, status);

      // Reload
      await loadEarnings();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final earningsProvider = NotifierProvider<EarningsNotifier, EarningsState>(() {
  return EarningsNotifier();
});
