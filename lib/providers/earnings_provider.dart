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
  /// This updates the commission status to approved and issues a credit transaction to the partner wallet.
  Future<bool> approvePayout(String commissionId) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Admin profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      // 1. Retrieve commission details
      final comm = state.commissions.cast<Commission?>().firstWhere((c) => c?.id == commissionId, orElse: () => null);
      if (comm == null) {
        state = state.copyWith(isLoading: false, errorMessage: 'Commission record not found.');
        return false;
      }

      // 2. Update status to approved in DB
      await _supabaseService.updateCommissionStatus(
        commissionId,
        CommissionStatus.approved,
        approvedBy: authProfile.id,
      );

      // Resolve property details for transaction description
      final property = ref.read(propertyProvider).properties.cast<Property?>().firstWhere(
            (p) => p?.id == comm.propertyId,
            orElse: () => null,
          );
      final propTitle = property?.title ?? 'Referred Property';

      // 3. Create wallet credit transaction log
      final Map<String, dynamic> txInsert = {
        'company_id': comm.companyId,
        'partner_id': comm.partnerId,
        'commission_id': comm.id,
        'type': TransactionType.credit.value,
        'amount': comm.commissionAmount,
        'description': 'Commission payout for property sale: $propTitle',
      };

      await _supabaseService.insert('transactions', txInsert);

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
      final Map<String, dynamic> txInsert = {
        'company_id': authProfile.companyId,
        'partner_id': authProfile.id,
        'type': TransactionType.withdrawal.value,
        'amount': amount,
        'status': TransactionStatus.pending.value,
        'description': 'Withdrawal request to ${authProfile.bankName} (${authProfile.accountNumber})',
      };

      await _supabaseService.insert('transactions', txInsert);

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
