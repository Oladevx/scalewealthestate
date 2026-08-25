import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

/// State representation for partner list and management operations.
class PartnerState {
  final List<Profile> partners;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;

  const PartnerState({
    this.partners = const [],
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 0,
    this.hasMore = true,
  });

  PartnerState copyWith({
    List<Profile>? partners,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
  }) {
    return PartnerState(
      partners: partners ?? this.partners,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

/// Riverpod Notifier that manages loading and changing status of partners.
class PartnerNotifier extends Notifier<PartnerState> {
  late final SupabaseService _supabaseService;
  String? _loadedCompanyId;
  PartnerState? _lastState;

  @override
  PartnerState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    
    final authState = ref.watch(authProvider);
    final profile = authState.profile;

    if (profile != null && (profile.role == UserRole.admin || profile.role == UserRole.platformAdmin)) {
      final companyId = profile.companyId;
      if (_loadedCompanyId != companyId) {
        _loadedCompanyId = companyId;
        _lastState = null;
        Future.microtask(() => loadPartners(companyId));
        return const PartnerState(isLoading: true);
      }
      return _lastState ?? const PartnerState();
    } else {
      _loadedCompanyId = null;
      _lastState = null;
      return const PartnerState();
    }
  }

  @override
  set state(PartnerState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  /// Load partner profiles for a given company with pagination support.
  Future<void> loadPartners(String? companyId, {int page = 0, bool append = false, int pageSize = 25}) async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _supabaseService.getProfilesByRole(
        UserRole.partner,
        companyId: companyId,
        page: page,
        pageSize: pageSize,
      );
      final combinedList = append ? [...state.partners, ...list] : list;
      state = PartnerState(
        partners: combinedList,
        isLoading: false,
        currentPage: page,
        hasMore: list.length >= pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadInitial(String? companyId) async {
    await loadPartners(companyId, page: 0, append: false);
  }

  Future<void> loadMore(String? companyId) async {
    if (!state.hasMore || state.isLoading) return;
    await loadPartners(companyId, page: state.currentPage + 1, append: true);
  }

  /// Generates a unique referral code.
  /// Format: {COMPANY_PREFIX}-{PARTNER_INITIALS}-{4_RANDOM_CHARS}
  String _generateReferralCode(String fullName, String companyName) {
    // 1. Get Company Prefix (e.g. "Scalewealth Estate" -> "SWE" or "SE")
    final companyWords = companyName.trim().split(RegExp(r'[\s_]+'));
    String companyPrefix = '';
    for (var word in companyWords) {
      if (word.isNotEmpty) {
        companyPrefix += word[0];
      }
    }
    if (companyPrefix.length < 2) {
      // Try camel case split e.g., ScaleWealthEstate
      final camelCaseWords = companyName.split(RegExp(r'(?=[A-Z])'));
      companyPrefix = camelCaseWords.where((w) => w.trim().isNotEmpty).map((w) => w.trim()[0]).join();
    }
    if (companyPrefix.length < 2) {
      companyPrefix = companyName.substring(0, math.min(3, companyName.length));
    }
    companyPrefix = companyPrefix.toUpperCase();

    // 2. Get Partner Initials (e.g. "Ola Can" -> "OC")
    final partnerWords = fullName.trim().replaceAll(RegExp(r'\s+'), ' ').split(' ');
    String partnerInitials = '';
    if (partnerWords.isEmpty || partnerWords[0].isEmpty) {
      partnerInitials = 'PT';
    } else if (partnerWords.length >= 2) {
      partnerInitials = '${partnerWords[0][0]}${partnerWords[1][0]}';
    } else {
      partnerInitials = partnerWords[0].length >= 2 ? partnerWords[0].substring(0, 2) : '${partnerWords[0][0]}X';
    }
    partnerInitials = partnerInitials.toUpperCase();

    // 3. Generate 4 Random Alphanumeric Characters
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = math.Random();
    final randomChars = List.generate(4, (index) => chars[rand.nextInt(chars.length)]).join();

    return '$companyPrefix-$partnerInitials-$randomChars';
  }

  /// Approves a partner, generating a referral code and enabling login/access.
  Future<bool> approvePartner(String partnerId, String fullName, String companyName) async {
    final company = ref.read(authProvider).company;
    if (company != null) {
      final plan = company.plan;
      final approvedCount = state.partners.where((p) => p.status == PartnerStatus.approved).length;
      if (approvedCount >= plan.maxPartners) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Partner limit reached. Your plan (${plan.name}) allows up to ${plan.maxPartners} approved partners. Please upgrade your plan or request a dedicated app.',
        );
        return false;
      }
    }

    state = state.copyWith(isLoading: true);
    try {
      final referralCode = _generateReferralCode(fullName, companyName);
      final updatedProfile = await _supabaseService.updateProfileStatus(
        partnerId,
        PartnerStatus.approved,
        referralCode: referralCode,
      );
      
      // Update local state list
      final updatedPartners = state.partners.map((p) {
        return p.id == partnerId ? updatedProfile : p;
      }).toList();

      state = state.copyWith(partners: updatedPartners, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Rejects a partner.
  Future<bool> rejectPartner(String partnerId) async {
    state = state.copyWith(isLoading: true);
    try {
      final updatedProfile = await _supabaseService.updateProfileStatus(
        partnerId,
        PartnerStatus.rejected,
      );

      final updatedPartners = state.partners.map((p) {
        return p.id == partnerId ? updatedProfile : p;
      }).toList();

      state = state.copyWith(partners: updatedPartners, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Suspends a partner.
  Future<bool> suspendPartner(String partnerId) async {
    state = state.copyWith(isLoading: true);
    try {
      final updatedProfile = await _supabaseService.updateProfileStatus(
        partnerId,
        PartnerStatus.suspended,
      );

      final updatedPartners = state.partners.map((p) {
        return p.id == partnerId ? updatedProfile : p;
      }).toList();

      state = state.copyWith(partners: updatedPartners, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

/// Provider for managing partners listing and updates.
final partnerProvider = NotifierProvider<PartnerNotifier, PartnerState>(() {
  return PartnerNotifier();
});
