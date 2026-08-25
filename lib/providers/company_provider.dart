import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class CompanyState {
  final Company? company;
  final bool isLoading;
  final String? errorMessage;

  const CompanyState({
    this.company,
    this.isLoading = false,
    this.errorMessage,
  });

  CompanyState copyWith({
    Company? company,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CompanyState(
      company: company ?? this.company,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class SelectedCompanyIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;

  @override
  set state(String? value) {
    super.state = value;
  }
}

final selectedCompanyIdProvider = NotifierProvider<SelectedCompanyIdNotifier, String?>(() {
  return SelectedCompanyIdNotifier();
});

class CompanyNotifier extends Notifier<CompanyState> {
  late final SupabaseService _supabaseService;
  String? _loadedCompanyId;
  CompanyState? _lastState;

  @override
  CompanyState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    
    final companyId = ref.watch(selectedCompanyIdProvider);

    if (companyId != null) {
      if (_loadedCompanyId != companyId) {
        _loadedCompanyId = companyId;
        _lastState = null;
        Future.microtask(() => loadCompany(companyId));
        return const CompanyState(isLoading: true);
      }
      return _lastState ?? const CompanyState();
    } else {
      _loadedCompanyId = null;
      _lastState = null;
      return const CompanyState();
    }
  }

  @override
  set state(CompanyState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  Future<void> loadCompany(String companyId) async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await _supabaseService.getById('companies', companyId);
      if (data != null) {
        state = CompanyState(company: Company.fromJson(data), isLoading: false);
      } else {
        state = const CompanyState(errorMessage: 'Company details not found.', isLoading: false);
      }
    } catch (e) {
      state = CompanyState(errorMessage: e.toString(), isLoading: false);
    }
  }

  Future<bool> updateCompany({
    required String name,
    String? email,
    String? phone,
    String? address,
    String? logoUrl,
    String? fbPixelId,
    String? fbCapiToken,
    bool? lpModuleEnabled,
    String? whatsappPhoneNumberId,
    String? whatsappWabaId,
    String? whatsappAccessToken,
    bool? whatsappEnabled,
    String? whatsappTemplateName,
    String? customDomain,
    bool? metaLeadEnabled,
    String? metaPageId,
    String? metaAppSecret,
    String? metaPageAccessToken,
    String? metaWebhookVerifyToken,
  }) async {
    final companyId = state.company?.id;
    if (companyId == null) return false;

    state = state.copyWith(isLoading: true);
    try {
      final updatedData = await _supabaseService.update('companies', companyId, {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'logo_url': logoUrl,
        'fb_pixel_id': fbPixelId,
        'fb_capi_token': fbCapiToken,
        'lp_module_enabled': ?lpModuleEnabled,
        'whatsapp_phone_number_id': whatsappPhoneNumberId,
        'whatsapp_waba_id': whatsappWabaId,
        'whatsapp_access_token': whatsappAccessToken,
        'whatsapp_enabled': ?whatsappEnabled,
        'whatsapp_template_name': whatsappTemplateName,
        'custom_domain': customDomain,
        'meta_lead_enabled': ?metaLeadEnabled,
        'meta_page_id': metaPageId,
        'meta_app_secret': metaAppSecret,
        'meta_page_access_token': metaPageAccessToken,
        'meta_webhook_verify_token': metaWebhookVerifyToken,
      });
      state = CompanyState(company: Company.fromJson(updatedData), isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final companyProvider = NotifierProvider<CompanyNotifier, CompanyState>(() {
  return CompanyNotifier();
});

final allCompaniesProvider = FutureProvider.autoDispose<List<Company>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getCompanies(excludeHidden: true);
});
