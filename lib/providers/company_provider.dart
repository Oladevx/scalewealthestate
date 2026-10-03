import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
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
    
    final selectedId = ref.watch(selectedCompanyIdProvider);
    final authState = ref.watch(authProvider);
    final userCompanyId = authState.profile?.companyId ?? authState.company?.id;
    final companyId = selectedId ?? userCompanyId;

    if (companyId != null) {
      if (authState.company?.id == companyId && _loadedCompanyId != companyId) {
        _loadedCompanyId = companyId;
        _lastState = CompanyState(company: authState.company, isLoading: false);
        return _lastState!;
      }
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
      if (authState.isLoading) {
        return const CompanyState(isLoading: true);
      }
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
      final comp = await _supabaseService.getCompany(companyId);
      if (comp != null) {
        _loadedCompanyId = companyId;
        state = CompanyState(company: comp, isLoading: false);
      } else {
        state = const CompanyState(errorMessage: 'Company details not found.', isLoading: false);
      }
    } catch (e) {
      state = CompanyState(errorMessage: e.toString(), isLoading: false);
    }
  }

  Future<bool> createCompany({
    required String name,
    String? email,
    String? phone,
    String? address,
    String? logoUrl,
    String? fbPixelId,
    String? fbCapiToken,
    bool lpModuleEnabled = true,
    String? whatsappPhoneNumberId,
    String? whatsappWabaId,
    String? whatsappAccessToken,
    bool whatsappEnabled = false,
    String whatsappTemplateName = 'property_inquiry_auto',
    String? customDomain,
    String? smartSmsApiKey,
    String? smartSmsSenderId,
    String? emailProvider,
    String? brevoApiKey,
    String? brevoSenderName,
    String? brevoSenderEmail,
    String? smtpHost,
    int? smtpPort,
    String? smtpUsername,
    String? smtpPassword,
    String? smtpSenderName,
    String? smtpSenderEmail,
    double? officeLat,
    double? officeLng,
    double? officeRadiusMeters,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final slugBase = name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '-')
          .replaceAll(RegExp(r'-+'), '-')
          .trim();
      final slug = '$slugBase-${DateTime.now().millisecondsSinceEpoch % 10000}';

      final newCompanyData = {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'logo_url': logoUrl,
        'fb_pixel_id': fbPixelId,
        'lp_module_enabled': lpModuleEnabled,
        'whatsapp_enabled': whatsappEnabled,
        'whatsapp_template_name': whatsappTemplateName,
        'custom_domain': customDomain,
        'slug': slug,
        'office_lat': officeLat,
        'office_lng': officeLng,
        'office_radius_meters': officeRadiusMeters ?? 300.0,
      };

      final insertedComp = await _supabaseService.insert('companies', newCompanyData);
      final newCompId = insertedComp['id'] as String;

      final secretsData = {
        'fb_capi_token': fbCapiToken,
        'whatsapp_phone_number_id': whatsappPhoneNumberId,
        'whatsapp_waba_id': whatsappWabaId,
        'whatsapp_access_token': whatsappAccessToken,
        'smart_sms_api_key': smartSmsApiKey,
        'smart_sms_sender_id': smartSmsSenderId ?? 'ScaleWealth',
        'email_provider': emailProvider ?? 'simulation',
        'brevo_api_key': brevoApiKey,
        'brevo_sender_name': brevoSenderName,
        'brevo_sender_email': brevoSenderEmail,
        'smtp_host': smtpHost,
        'smtp_port': smtpPort ?? 587,
        'smtp_username': smtpUsername,
        'smtp_password': smtpPassword,
        'smtp_sender_name': smtpSenderName,
        'smtp_sender_email': smtpSenderEmail,
      };
      await _supabaseService.upsertCompanySecrets(newCompId, secretsData);

      final merged = {
        ...insertedComp,
        ...secretsData,
      };
      final newComp = Company.fromJson(merged);

      // Link new company to user profile if user has none
      final currentUser = SupabaseConfig.client.auth.currentUser;
      if (currentUser != null) {
        try {
          await _supabaseService.update('profiles', currentUser.id, {
            'company_id': newComp.id,
          });
        } catch (e) {
          debugPrint('Error linking profile to new company: $e');
        }
      }

      ref.read(selectedCompanyIdProvider.notifier).select(newComp.id);
      _loadedCompanyId = newComp.id;
      state = CompanyState(company: newComp, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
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
    String? smartSmsApiKey,
    String? smartSmsSenderId,
    String? emailProvider,
    String? brevoApiKey,
    String? brevoSenderName,
    String? brevoSenderEmail,
    String? smtpHost,
    int? smtpPort,
    String? smtpUsername,
    String? smtpPassword,
    String? smtpSenderName,
    String? smtpSenderEmail,
    double? officeLat,
    double? officeLng,
    double? officeRadiusMeters,
  }) async {
    final companyId = state.company?.id;
    if (companyId == null) {
      return createCompany(
        name: name,
        email: email,
        phone: phone,
        address: address,
        logoUrl: logoUrl,
        fbPixelId: fbPixelId,
        fbCapiToken: fbCapiToken,
        lpModuleEnabled: lpModuleEnabled ?? true,
        whatsappPhoneNumberId: whatsappPhoneNumberId,
        whatsappWabaId: whatsappWabaId,
        whatsappAccessToken: whatsappAccessToken,
        whatsappEnabled: whatsappEnabled ?? false,
        whatsappTemplateName: whatsappTemplateName ?? 'property_inquiry_auto',
        customDomain: customDomain,
        smartSmsApiKey: smartSmsApiKey,
        smartSmsSenderId: smartSmsSenderId,
        emailProvider: emailProvider,
        brevoApiKey: brevoApiKey,
        brevoSenderName: brevoSenderName,
        brevoSenderEmail: brevoSenderEmail,
        smtpHost: smtpHost,
        smtpPort: smtpPort,
        smtpUsername: smtpUsername,
        smtpPassword: smtpPassword,
        smtpSenderName: smtpSenderName,
        smtpSenderEmail: smtpSenderEmail,
        officeLat: officeLat,
        officeLng: officeLng,
        officeRadiusMeters: officeRadiusMeters,
      );
    }

    state = state.copyWith(isLoading: true);
    try {
      final safeCompanyPayload = {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'logo_url': logoUrl,
        'fb_pixel_id': fbPixelId,
        'lp_module_enabled': lpModuleEnabled,
        'whatsapp_enabled': whatsappEnabled,
        'whatsapp_template_name': whatsappTemplateName,
        'custom_domain': customDomain,
        'meta_lead_enabled': metaLeadEnabled,
        'office_lat': officeLat,
        'office_lng': officeLng,
        'office_radius_meters': officeRadiusMeters ?? 300.0,
      };
      final updatedData = await _supabaseService.update('companies', companyId, safeCompanyPayload);

      final secretsPayload = {
        'fb_capi_token': fbCapiToken,
        'whatsapp_phone_number_id': whatsappPhoneNumberId,
        'whatsapp_waba_id': whatsappWabaId,
        'whatsapp_access_token': whatsappAccessToken,
        'meta_page_id': metaPageId,
        'meta_app_secret': metaAppSecret,
        'meta_page_access_token': metaPageAccessToken,
        'meta_webhook_verify_token': metaWebhookVerifyToken,
        'smart_sms_api_key': smartSmsApiKey,
        'smart_sms_sender_id': smartSmsSenderId,
        'email_provider': emailProvider,
        'brevo_api_key': brevoApiKey,
        'brevo_sender_name': brevoSenderName,
        'brevo_sender_email': brevoSenderEmail,
        'smtp_host': smtpHost,
        'smtp_port': smtpPort,
        'smtp_username': smtpUsername,
        'smtp_password': smtpPassword,
        'smtp_sender_name': smtpSenderName,
        'smtp_sender_email': smtpSenderEmail,
      };
      final updatedSecrets = await _supabaseService.upsertCompanySecrets(companyId, secretsPayload);

      final merged = {
        ...updatedData,
        ...secretsPayload,
        ...?updatedSecrets,
      };
      state = CompanyState(company: Company.fromJson(merged), isLoading: false);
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
