import 'package:flutter/foundation.dart';

@immutable
class Company {
  final String id;
  final String name;
  final String? logoUrl;
  final String? email;
  final String? phone;
  final String? address;
  final DateTime createdAt;
  final String subscriptionTier;
  final String subscriptionStatus;
  final DateTime? subscriptionExpiresAt;
  final bool isHidden;
  final int? customLeadLimit;
  final String? fbPixelId;
  final String? fbCapiToken;
  final bool lpModuleEnabled;
  final String? whatsappPhoneNumberId;
  final String? whatsappWabaId;
  final String? whatsappAccessToken;
  final bool whatsappEnabled;
  final String whatsappTemplateName;
  final String? customDomain;
  final String? slug;
  final String? bio;
  final String? bannerUrl;
  final bool metaLeadEnabled;
  final String? metaPageId;
  final String? metaAppSecret;
  final String? metaPageAccessToken;
  final String? metaWebhookVerifyToken;
  final double? officeLat;
  final double? officeLng;
  final double? officeRadiusMeters;
  final String? geminiApiKey;
  final String? emailProvider;
  final String? smtpHost;
  final int? smtpPort;
  final String? smtpUsername;
  final String? smtpPassword;
  final String? smtpSenderName;
  final String? smtpSenderEmail;
  final String? brevoApiKey;
  final String? brevoSenderName;
  final String? brevoSenderEmail;
  final String? smartSmsApiKey;
  final String? smartSmsSenderId;

  String? get termiiApiKey => smartSmsApiKey;
  String? get termiiSenderId => smartSmsSenderId;

  const Company({
    required this.id,
    required this.name,
    this.logoUrl,
    this.email,
    this.phone,
    this.address,
    required this.createdAt,
    this.subscriptionTier = 'free',
    this.subscriptionStatus = 'trialing',
    this.subscriptionExpiresAt,
    this.isHidden = false,
    this.customLeadLimit,
    this.fbPixelId,
    this.fbCapiToken,
    this.lpModuleEnabled = true,
    this.whatsappPhoneNumberId,
    this.whatsappWabaId,
    this.whatsappAccessToken,
    this.whatsappEnabled = false,
    this.whatsappTemplateName = 'property_inquiry_auto',
    this.customDomain,
    this.slug,
    this.bio,
    this.bannerUrl,
    this.metaLeadEnabled = false,
    this.metaPageId,
    this.metaAppSecret,
    this.metaPageAccessToken,
    this.metaWebhookVerifyToken,
    this.officeLat,
    this.officeLng,
    this.officeRadiusMeters = 300.0,
    this.geminiApiKey,
    this.emailProvider = 'simulation',
    this.smtpHost,
    this.smtpPort = 587,
    this.smtpUsername,
    this.smtpPassword,
    this.smtpSenderName,
    this.smtpSenderEmail,
    this.brevoApiKey,
    this.brevoSenderName,
    this.brevoSenderEmail,
    this.smartSmsApiKey,
    this.smartSmsSenderId = 'ScaleWealth',
  });

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Agency',
      logoUrl: json['logo_url'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      subscriptionTier: (json['subscription_tier'] as String?) ?? 'free',
      subscriptionStatus: (json['subscription_status'] as String?) ?? 'trialing',
      subscriptionExpiresAt: json['subscription_expires_at'] != null
          ? DateTime.tryParse(json['subscription_expires_at'].toString())
          : null,
      isHidden: (json['is_hidden'] as bool?) ?? false,
      customLeadLimit: (json['custom_lead_limit'] as num?)?.toInt(),
      fbPixelId: json['fb_pixel_id'] as String?,
      fbCapiToken: json['fb_capi_token'] as String?,
      lpModuleEnabled: (json['lp_module_enabled'] as bool?) ?? true,
      whatsappPhoneNumberId: json['whatsapp_phone_number_id'] as String?,
      whatsappWabaId: json['whatsapp_waba_id'] as String?,
      whatsappAccessToken: json['whatsapp_access_token'] as String?,
      whatsappEnabled: (json['whatsapp_enabled'] as bool?) ?? false,
      whatsappTemplateName: (json['whatsapp_template_name'] as String?) ?? 'property_inquiry_auto',
      customDomain: json['custom_domain'] as String?,
      slug: json['slug'] as String?,
      bio: json['bio'] as String?,
      bannerUrl: json['banner_url'] as String?,
      metaLeadEnabled: (json['meta_lead_enabled'] as bool?) ?? false,
      metaPageId: json['meta_page_id'] as String?,
      metaAppSecret: json['meta_app_secret'] as String?,
      metaPageAccessToken: json['meta_page_access_token'] as String?,
      metaWebhookVerifyToken: json['meta_webhook_verify_token'] as String?,
      officeLat: (json['office_lat'] as num?)?.toDouble(),
      officeLng: (json['office_lng'] as num?)?.toDouble(),
      officeRadiusMeters: (json['office_radius_meters'] as num?)?.toDouble() ?? 300.0,
      geminiApiKey: json['gemini_api_key'] as String?,
      emailProvider: json['email_provider'] as String? ?? 'simulation',
      smtpHost: json['smtp_host'] as String?,
      smtpPort: json['smtp_port'] as int? ?? 587,
      smtpUsername: json['smtp_username'] as String?,
      smtpPassword: json['smtp_password'] as String?,
      smtpSenderName: json['smtp_sender_name'] as String?,
      smtpSenderEmail: json['smtp_sender_email'] as String?,
      brevoApiKey: json['brevo_api_key'] as String?,
      brevoSenderName: json['brevo_sender_name'] as String?,
      brevoSenderEmail: json['brevo_sender_email'] as String?,
      smartSmsApiKey: json['smart_sms_api_key'] as String?,
      smartSmsSenderId: json['smart_sms_sender_id'] as String? ?? 'ScaleWealth',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logo_url': logoUrl,
      'email': email,
      'phone': phone,
      'address': address,
      'created_at': createdAt.toIso8601String(),
      'subscription_tier': subscriptionTier,
      'subscription_status': subscriptionStatus,
      'subscription_expires_at': subscriptionExpiresAt?.toIso8601String(),
      'is_hidden': isHidden,
      'custom_lead_limit': customLeadLimit,
      'fb_pixel_id': fbPixelId,
      'fb_capi_token': fbCapiToken,
      'lp_module_enabled': lpModuleEnabled,
      'whatsapp_phone_number_id': whatsappPhoneNumberId,
      'whatsapp_waba_id': whatsappWabaId,
      'whatsapp_access_token': whatsappAccessToken,
      'whatsapp_enabled': whatsappEnabled,
      'whatsapp_template_name': whatsappTemplateName,
      'custom_domain': customDomain,
      'slug': slug,
      'bio': bio,
      'banner_url': bannerUrl,
      'meta_lead_enabled': metaLeadEnabled,
      'meta_page_id': metaPageId,
      'meta_app_secret': metaAppSecret,
      'meta_page_access_token': metaPageAccessToken,
      'meta_webhook_verify_token': metaWebhookVerifyToken,
      'office_lat': officeLat,
      'office_lng': officeLng,
      'office_radius_meters': officeRadiusMeters,
      'gemini_api_key': geminiApiKey,
      'email_provider': emailProvider,
      'smtp_host': smtpHost,
      'smtp_port': smtpPort,
      'smtp_username': smtpUsername,
      'smtp_password': smtpPassword,
      'smtp_sender_name': smtpSenderName,
      'smtp_sender_email': smtpSenderEmail,
      'brevo_api_key': brevoApiKey,
      'brevo_sender_name': brevoSenderName,
      'brevo_sender_email': brevoSenderEmail,
      'smart_sms_api_key': smartSmsApiKey,
      'smart_sms_sender_id': smartSmsSenderId,
    };
  }

  Company copyWith({
    String? id,
    String? name,
    String? logoUrl,
    String? email,
    String? phone,
    String? address,
    DateTime? createdAt,
    String? subscriptionTier,
    String? subscriptionStatus,
    DateTime? subscriptionExpiresAt,
    bool? isHidden,
    Object? customLeadLimit = const Object(),
    String? fbPixelId,
    String? fbCapiToken,
    bool? lpModuleEnabled,
    String? whatsappPhoneNumberId,
    String? whatsappWabaId,
    String? whatsappAccessToken,
    bool? whatsappEnabled,
    String? whatsappTemplateName,
    Object? customDomain = const Object(),
    bool? metaLeadEnabled,
    String? metaPageId,
    String? metaAppSecret,
    String? metaPageAccessToken,
    String? metaWebhookVerifyToken,
    double? officeLat,
    double? officeLng,
    double? officeRadiusMeters,
    String? geminiApiKey,
    String? emailProvider,
    String? smtpHost,
    int? smtpPort,
    String? smtpUsername,
    String? smtpPassword,
    String? smtpSenderName,
    String? smtpSenderEmail,
    String? brevoApiKey,
    String? brevoSenderName,
    String? brevoSenderEmail,
    String? smartSmsApiKey,
    String? smartSmsSenderId,
  }) {
    return Company(
      id: id ?? this.id,
      name: name ?? this.name,
      logoUrl: logoUrl ?? this.logoUrl,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      isHidden: isHidden ?? this.isHidden,
      customLeadLimit: customLeadLimit == const Object()
          ? this.customLeadLimit
          : (customLeadLimit as int?),
      fbPixelId: fbPixelId ?? this.fbPixelId,
      fbCapiToken: fbCapiToken ?? this.fbCapiToken,
      lpModuleEnabled: lpModuleEnabled ?? this.lpModuleEnabled,
      whatsappPhoneNumberId: whatsappPhoneNumberId ?? this.whatsappPhoneNumberId,
      whatsappWabaId: whatsappWabaId ?? this.whatsappWabaId,
      whatsappAccessToken: whatsappAccessToken ?? this.whatsappAccessToken,
      whatsappEnabled: whatsappEnabled ?? this.whatsappEnabled,
      whatsappTemplateName: whatsappTemplateName ?? this.whatsappTemplateName,
      customDomain: customDomain == const Object()
          ? this.customDomain
          : (customDomain as String?),
      metaLeadEnabled: metaLeadEnabled ?? this.metaLeadEnabled,
      metaPageId: metaPageId ?? this.metaPageId,
      metaAppSecret: metaAppSecret ?? this.metaAppSecret,
      metaPageAccessToken: metaPageAccessToken ?? this.metaPageAccessToken,
      metaWebhookVerifyToken: metaWebhookVerifyToken ?? this.metaWebhookVerifyToken,
      officeLat: officeLat ?? this.officeLat,
      officeLng: officeLng ?? this.officeLng,
      officeRadiusMeters: officeRadiusMeters ?? this.officeRadiusMeters,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      emailProvider: emailProvider ?? this.emailProvider,
      smtpHost: smtpHost ?? this.smtpHost,
      smtpPort: smtpPort ?? this.smtpPort,
      smtpUsername: smtpUsername ?? this.smtpUsername,
      smtpPassword: smtpPassword ?? this.smtpPassword,
      smtpSenderName: smtpSenderName ?? this.smtpSenderName,
      smtpSenderEmail: smtpSenderEmail ?? this.smtpSenderEmail,
      brevoApiKey: brevoApiKey ?? this.brevoApiKey,
      brevoSenderName: brevoSenderName ?? this.brevoSenderName,
      brevoSenderEmail: brevoSenderEmail ?? this.brevoSenderEmail,
      smartSmsApiKey: smartSmsApiKey ?? this.smartSmsApiKey,
      smartSmsSenderId: smartSmsSenderId ?? this.smartSmsSenderId,
    );
  }
}

class SubscriptionPlan {
  final String tier; // 'basic', 'growth', 'enterprise'
  final String name;
  final int price;
  final int maxListings;
  final int maxPartners;
  final int maxLeadsPerMonth;
  final List<String> features;

  const SubscriptionPlan({
    required this.tier,
    required this.name,
    required this.price,
    required this.maxListings,
    required this.maxPartners,
    required this.maxLeadsPerMonth,
    required this.features,
  });

  static const free = SubscriptionPlan(
    tier: 'free',
    name: 'Free Trial',
    price: 0,
    maxListings: 2,
    maxPartners: 1,
    maxLeadsPerMonth: 10,
    features: [
      '7-Day Free Trial',
      'Up to 2 listings',
      'Up to 1 registered partner',
      '10 leads per month',
      'Shared ScaleWealth App branding',
      'No Custom Domain or White-labeling',
    ],
  );

  static const basic = SubscriptionPlan(
    tier: 'basic',
    name: 'Starter Plan',
    price: 25000,
    maxListings: 10,
    maxPartners: 5,
    maxLeadsPerMonth: 150,
    features: [
      'Basic Listings (up to 10)',
      'Lead Pipeline (up to 5 Partners)',
      '150 Leads per Month',
    ],
  );

  static const growth = SubscriptionPlan(
    tier: 'growth',
    name: 'Agency Growth',
    price: 50000,
    maxListings: 50,
    maxPartners: 25,
    maxLeadsPerMonth: 500,
    features: [
      'Up to 50 Listings',
      'Up to 25 Partners',
      '500 Leads per Month',
      'Push Notifications',
      'Analytics Panel',
      'Custom Logo Branding',
    ],
  );

  static const enterprise = SubscriptionPlan(
    tier: 'enterprise',
    name: 'Unlimited Scale',
    price: 100000,
    maxListings: 999999,
    maxPartners: 999999,
    maxLeadsPerMonth: 999999,
    features: [
      'Unlimited Listings & Partners',
      'Unlimited Leads per Month',
      'Push Notifications',
      'Analytics Panel',
      'Custom Logo Branding',
      'Priority Ledger & Support',
    ],
  );

  static SubscriptionPlan fromTier(String tier) {
    switch (tier.toLowerCase()) {
      case 'free':
        return free;
      case 'growth':
        return growth;
      case 'enterprise':
        return enterprise;
      case 'basic':
      default:
        return basic;
    }
  }
}

extension CompanySubscriptionExtension on Company {
  SubscriptionPlan get plan => SubscriptionPlan.fromTier(subscriptionTier);

  bool get isTrialing => subscriptionStatus == 'trialing';
  bool get isActive => subscriptionStatus == 'active';
  bool get isPastDue => subscriptionStatus == 'past_due';
  bool get isSuspended => subscriptionStatus == 'suspended';

  bool get isSubscriptionActive {
    if (isSuspended) return false;
    if (subscriptionExpiresAt == null) return true;
    return subscriptionExpiresAt!.isAfter(DateTime.now());
  }

  int get effectiveLeadLimit {
    if (customLeadLimit != null) return customLeadLimit!;
    return plan.maxLeadsPerMonth;
  }
}

