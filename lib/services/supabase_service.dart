import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';

/// Provider for the base SupabaseService.
final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});

/// Base service providing common CRUD operations against Supabase tables.
///
/// All methods operate on a given [table] name and return decoded JSON maps.
/// Use [companyId] filtering in multi-tenant scenarios where rows are
/// scoped by a `company_id` column.
///
/// Example:
/// ```dart
/// final service = SupabaseService();
/// final properties = await service.getAll('properties', companyId: '123');
/// ```
class SupabaseService {
  /// The Supabase client used for all database operations.
  final SupabaseClient _client = SupabaseConfig.client;

  /// Fetches rows from [table] with optional pagination and company filtering.
  Future<List<Map<String, dynamic>>> getAll(
    String table, {
    String? companyId,
    int? page,
    int pageSize = 25,
  }) async {
    try {
      var query = _client.from(table).select();

      if (companyId != null) {
        query = query.eq('company_id', companyId);
      }

      if (page != null) {
        final from = page * pageSize;
        final to = from + pageSize - 1;
        final response = await query.order('created_at', ascending: false).range(from, to);
        return List<Map<String, dynamic>>.from(response);
      }

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('SupabaseService list query failed (returning empty): $e');
      return [];
    }
  }

  /// Returns total count of records in [table] for a given [companyId].
  Future<int> getCount(String table, {String? companyId}) async {
    try {
      var query = _client.from(table).select();
      if (companyId != null) {
        query = query.eq('company_id', companyId);
      }
      final response = await query;
      return (response as List).length;
    } catch (e) {
      debugPrint('SupabaseService count query failed (returning 0): $e');
      return 0;
    }
  }

  /// Fetches a single row from [table] by its primary key [id].
  ///
  /// Returns `null` if no matching row is found.
  Future<Map<String, dynamic>?> getById(String table, String id) async {
    final response =
        await _client.from(table).select().eq('id', id).maybeSingle();
    return response;
  }

  /// Executes a database function (RPC) with the given [params].
  Future<T?> rpc<T>(String fn, [Map<String, dynamic>? params]) async {
    return await _client.rpc<T>(fn, params: params ?? {});
  }

  /// Inserts [data] into [table] and returns the newly created row.
  Future<Map<String, dynamic>> insert(
    String table,
    Map<String, dynamic> data,
  ) async {
    final response =
        await _client.from(table).insert(data).select().single();
    return response;
  }

  /// Updates the row identified by [id] in [table] with the provided [data].
  ///
  /// Returns the updated row.
  Future<Map<String, dynamic>> update(
    String table,
    String id,
    Map<String, dynamic> data,
  ) async {
    final response =
        await _client.from(table).update(data).eq('id', id).select().single();
    return response;
  }

  /// Deletes the row identified by [id] from [table].
  Future<void> delete(String table, String id) async {
    await _client.from(table).delete().eq('id', id);
  }

  /// Bulk inserts multiple records into [table] and returns the newly inserted rows.
  Future<List<Map<String, dynamic>>> bulkInsert(
    String table,
    List<Map<String, dynamic>> records,
  ) async {
    if (records.isEmpty) return [];
    final response = await _client.from(table).insert(records).select();
    return List<Map<String, dynamic>>.from(response);
  }

  /// Bulk updates rows matching the list of [ids] in [table] with the provided [data].
  /// Returns the updated rows.
  Future<List<Map<String, dynamic>>> bulkUpdate(
    String table,
    List<String> ids,
    Map<String, dynamic> data,
  ) async {
    if (ids.isEmpty) return [];
    final response = await _client.from(table).update(data).inFilter('id', ids).select();
    return List<Map<String, dynamic>>.from(response);
  }

  /// Bulk deletes rows matching the list of [ids] from [table].
  Future<void> bulkDelete(String table, List<String> ids) async {
    if (ids.isEmpty) return;
    await _client.from(table).delete().inFilter('id', ids);
  }

  // ─── Type-Safe Helpers ───

  /// Fetches properties with optional company filtering and pagination.
  Future<List<Property>> getProperties({String? companyId, int? page, int pageSize = 25}) async {
    final list = await getAll('properties', companyId: companyId, page: page, pageSize: pageSize);
    return list.map((json) => Property.fromJson(json)).toList();
  }

  /// Fetches a single property by ID.
  Future<Property?> getProperty(String id) async {
    final data = await getById('properties', id);
    return data != null ? Property.fromJson(data) : null;
  }

  /// Fetches a single profile by ID.
  Future<Profile?> getProfile(String id) async {
    final data = await getById('profiles', id);
    return data != null ? Profile.fromJson(data) : null;
  }

  /// Fetches private company secrets for [companyId].
  ///
  /// Protected by Row Level Security: will return null if caller is not
  /// the company administrator or platform administrator.
  Future<Map<String, dynamic>?> getCompanySecrets(String companyId) async {
    try {
      final response = await _client
          .from('company_secrets')
          .select()
          .eq('company_id', companyId)
          .maybeSingle();
      return response != null ? Map<String, dynamic>.from(response) : null;
    } catch (e) {
      debugPrint('SupabaseService.getCompanySecrets: $e');
      return null;
    }
  }

  /// Inserts or updates private credentials in `company_secrets`.
  Future<Map<String, dynamic>?> upsertCompanySecrets(
    String companyId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final cleanPayload = Map<String, dynamic>.from(payload)
        ..removeWhere((_, v) => v == null);
      final data = {
        ...cleanPayload,
        'company_id': companyId,
        'updated_at': DateTime.now().toIso8601String(),
      };
      final response = await _client
          .from('company_secrets')
          .upsert(data, onConflict: 'company_id')
          .select()
          .maybeSingle();
      return response != null ? Map<String, dynamic>.from(response) : null;
    } catch (e) {
      debugPrint('SupabaseService.upsertCompanySecrets: $e');
      return null;
    }
  }

  /// Fetches a single company by ID, merging private secrets if authorized.
  Future<Company?> getCompany(String id) async {
    final data = await getById('companies', id);
    if (data == null) return null;
    final merged = Map<String, dynamic>.from(data);
    final secrets = await getCompanySecrets(id);
    if (secrets != null) {
      merged.addAll(secrets);
    }
    return Company.fromJson(merged);
  }

  /// Fetches all registered companies sorted by name.
  /// If [excludeHidden] is true, only returns companies where is_hidden is false.
  /// Reads from the public view so only non-sensitive branding fields are exposed.
  Future<List<Company>> getCompanies({bool excludeHidden = false}) async {
    var query = _client.from('companies_public_view').select();
    if (excludeHidden) {
      query = query.eq('is_hidden', false);
    }
    final response = await query.order('name', ascending: true);
    return List<Map<String, dynamic>>.from(response)
        .map((json) => Company.fromJson(json))
        .toList();
  }

  /// Fetches a single company's public branding info (no sensitive fields).
  Future<Company?> getPublicCompany(String id) async {
    final data = await _client
        .from('companies_public_view')
        .select()
        .eq('id', id)
        .maybeSingle();
    return data != null ? Company.fromJson(data) : null;
  }

  /// Updates a company's subscription tier, status, and expiration.
  Future<Company> updateCompanySubscription(
    String companyId, {
    required String tier,
    required String status,
    required DateTime expiresAt,
    int? customLeadLimit,
  }) async {
    final response = await update('companies', companyId, {
      'subscription_tier': tier,
      'subscription_status': status,
      'subscription_expires_at': expiresAt.toIso8601String(),
      'custom_lead_limit': customLeadLimit,
    });
    return Company.fromJson(response);
  }

  /// Fetches the monthly lead count for a company using the database RPC.
  Future<int> getMonthlyLeadCount(String companyId) async {
    final response = await _client.rpc(
      'get_monthly_lead_count',
      params: {'p_company_id': companyId},
    );
    return response as int;
  }

  /// Fetches leads with optional company, partner, and pagination filters.
  Future<List<Lead>> getLeads({String? companyId, String? partnerId, int? page, int pageSize = 25}) async {
    try {
      dynamic query = _client.from('leads').select();
      if (companyId != null) {
        query = query.eq('company_id', companyId);
      }
      if (partnerId != null) {
        query = query.eq('partner_id', partnerId);
      }
      if (page != null) {
        final from = page * pageSize;
        final to = from + pageSize - 1;
        query = query.order('created_at', ascending: false).range(from, to);
      } else {
        query = query.order('created_at', ascending: false);
      }
      final response = await query;
      final rawList = response as List;
      return rawList
          .map((item) => Lead.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (e) {
      debugPrint('SupabaseService list query failed (returning empty): $e');
      return [];
    }
  }

  /// Uploads a file (bytes) to a Supabase Storage bucket and returns its public URL.
  Future<String> uploadFile(
    String bucket,
    String path,
    Uint8List bytes, {
    String? mimeType,
  }) async {
    final storage = _client.storage.from(bucket);
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: mimeType, upsert: true),
    );
    return storage.getPublicUrl(path);
  }

  /// Fetches all profiles with a specific role, optional company filter, and pagination.
  Future<List<Profile>> getProfilesByRole(UserRole role, {String? companyId, int? page, int pageSize = 25}) async {
    try {
      dynamic query = _client.from('profiles').select().eq('role', role.value);
      if (companyId != null) {
        query = query.eq('company_id', companyId);
      }
      if (page != null) {
        final from = page * pageSize;
        final to = from + pageSize - 1;
        query = query.order('created_at', ascending: false).range(from, to);
      } else {
        query = query.order('created_at', ascending: false);
      }
      final response = await query;
      final rawList = response as List;
      return rawList
          .map((item) => Profile.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (e) {
      debugPrint('SupabaseService list query failed (returning empty): $e');
      return [];
    }
  }

  /// Updates a profile status (and optionally referral code).
  Future<Profile> updateProfileStatus(
    String profileId,
    PartnerStatus status, {
    String? referralCode,
  }) async {
    final Map<String, dynamic> data = {'status': status.value};
    if (referralCode != null) {
      data['referral_code'] = referralCode;
    }
    final response = await update('profiles', profileId, data);
    return Profile.fromJson(response);
  }

  /// Resolves a profile using its unique referral code.
  Future<Profile?> getProfileByReferralCode(String code) async {
    final data = await _client.from('profiles').select().eq('referral_code', code).maybeSingle();
    return data != null ? Profile.fromJson(data) : null;
  }

  /// Logs a referral link click.
  Future<void> logReferralClick({
    required String referralCode,
    required String propertyId,
    String? partnerId,
    String? userAgent,
    String? ipAddress,
  }) async {
    await _client.from('referral_clicks').insert({
      'referral_code': referralCode,
      'property_id': propertyId,
      'partner_id': partnerId,
      'user_agent': userAgent,
      'ip_address': ipAddress,
    });
  }

  /// Inserts a new lead and returns it as a type-safe Lead model.
  Future<Lead> createLead(Map<String, dynamic> data) async {
    final response = await insert('leads', data);
    return Lead.fromJson(response);
  }

  /// Updates a lead's pipeline stage and notes.
  Future<Lead> updateLeadStage(String leadId, LeadStage stage, {String? notes}) async {
    final Map<String, dynamic> data = {
      'stage': stage.value,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (notes != null) {
      data['notes'] = notes;
    }
    final response = await update('leads', leadId, data);
    return Lead.fromJson(response);
  }

  /// Fetches inspections with optional filtering by company, buyer, partner, and pagination.
  Future<List<Inspection>> getInspections({
    String? companyId,
    String? buyerId,
    String? partnerId,
    int? page,
    int pageSize = 25,
  }) async {
    dynamic query = _client.from('inspections').select();
    if (companyId != null) {
      query = query.eq('company_id', companyId);
    }
    if (buyerId != null) {
      query = query.eq('buyer_id', buyerId);
    }
    if (partnerId != null) {
      query = query.eq('partner_id', partnerId);
    }
    if (page != null) {
      final from = page * pageSize;
      final to = from + pageSize - 1;
      query = query.order('created_at', ascending: false).range(from, to);
    } else {
      query = query.order('created_at', ascending: false);
    }
    final response = await query;
    return List<Map<String, dynamic>>.from(response)
        .map((json) => Inspection.fromJson(json))
        .toList();
  }

  /// Inserts a new inspection and returns it as a type-safe Inspection model.
  Future<Inspection> createInspection(Map<String, dynamic> data) async {
    final response = await insert('inspections', data);
    return Inspection.fromJson(response);
  }

  /// Updates an inspection's status and notes.
  Future<Inspection> updateInspectionStatus(
    String inspectionId,
    InspectionStatus status, {
    String? notes,
  }) async {
    final Map<String, dynamic> data = {
      'status': status.value,
    };
    if (notes != null) {
      data['notes'] = notes;
    }
    final response = await update('inspections', inspectionId, data);
    return Inspection.fromJson(response);
  }

  /// Fetches commissions with optional company, partner, and pagination filtering.
  Future<List<Commission>> getCommissions({
    String? companyId,
    String? partnerId,
    int? page,
    int pageSize = 25,
  }) async {
    dynamic query = _client.from('commissions').select();
    if (companyId != null) {
      query = query.eq('company_id', companyId);
    }
    if (partnerId != null) {
      query = query.eq('partner_id', partnerId);
    }
    if (page != null) {
      final from = page * pageSize;
      final to = from + pageSize - 1;
      query = query.order('created_at', ascending: false).range(from, to);
    } else {
      query = query.order('created_at', ascending: false);
    }
    final response = await query;
    return List<Map<String, dynamic>>.from(response)
        .map((json) => Commission.fromJson(json))
        .toList();
  }

  /// Records a new pending commission.
  Future<Commission> createCommission(Map<String, dynamic> data) async {
    final response = await insert('commissions', data);
    return Commission.fromJson(response);
  }

  /// Updates a commission's status, record approved details.
  Future<Commission> updateCommissionStatus(
    String commissionId,
    CommissionStatus status, {
    String? approvedBy,
  }) async {
    final Map<String, dynamic> data = {
      'status': status.value,
    };
    if (approvedBy != null) {
      data['approved_by'] = approvedBy;
      data['approved_at'] = DateTime.now().toIso8601String();
    }
    final response = await update('commissions', commissionId, data);
    return Commission.fromJson(response);
  }

  /// Fetches transaction logs with optional company and partner filtering.
  Future<List<Transaction>> getTransactions({String? companyId, String? partnerId, int? page, int pageSize = 25}) async {
    dynamic query = _client.from('transactions').select();
    if (companyId != null) {
      query = query.eq('company_id', companyId);
    }
    if (partnerId != null) {
      query = query.eq('partner_id', partnerId);
    }
    if (page != null) {
      final from = page * pageSize;
      final to = from + pageSize - 1;
      query = query.order('created_at', ascending: false).range(from, to);
    } else {
      query = query.order('created_at', ascending: false);
    }
    final response = await query;
    return List<Map<String, dynamic>>.from(response)
        .map((json) => Transaction.fromJson(json))
        .toList();
  }

  /// Fetches campaign logs with company filtering and pagination.
  Future<List<Campaign>> getCampaigns(String companyId, {int? page, int pageSize = 25}) async {
    dynamic query = _client.from('campaigns').select().eq('company_id', companyId);
    if (page != null) {
      final from = page * pageSize;
      final to = from + pageSize - 1;
      query = query.order('created_at', ascending: false).range(from, to);
    } else {
      query = query.order('created_at', ascending: false);
    }
    final response = await query;
    return List<Map<String, dynamic>>.from(response)
        .map((json) => Campaign.fromJson(json))
        .toList();
  }

  /// Fetches pre-computed dashboard statistics for a company using database RPC.
  Future<Map<String, dynamic>> getDashboardStats(String companyId) async {
    try {
      final response = await _client.rpc(
        'get_dashboard_stats',
        params: {'p_company_id': companyId},
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('SupabaseService map query failed (returning empty): $e');
      return {};
    }
  }

  /// Fetches pre-computed performance analytics for a company using database RPC.
  Future<Map<String, dynamic>> getAnalyticsStats(String companyId, {required String period}) async {
    try {
      final response = await _client.rpc(
        'get_analytics_stats',
        params: {
          'p_company_id': companyId,
          'p_period': period,
        },
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('SupabaseService map query failed (returning empty): $e');
      return {};
    }
  }

  /// Logs a campaign share event to database
  Future<void> logCampaignShare(String campaignId, String platform) async {
    await _client.from('campaign_shares').insert({
      'campaign_id': campaignId,
      'platform': platform,
    });
  }

  /// Retrieves a daily report for a specific company and date.
  Future<DailyReport?> getDailyReport(String companyId, DateTime date) async {
    final dateStr = date.toIso8601String().split('T').first;
    final response = await _client
        .from('daily_reports')
        .select()
        .eq('company_id', companyId)
        .eq('report_date', dateStr)
        .maybeSingle();
    if (response == null) return null;
    return DailyReport.fromJson(response);
  }

  /// Triggers the database generator function to aggregate data for a specific date.
  Future<void> triggerReportCompilation(String companyId, DateTime date) async {
    final dateStr = date.toIso8601String().split('T').first;
    await _client.rpc('generate_daily_report_for_company', params: {
      'p_company_id': companyId,
      'p_date': dateStr,
    });
  }


  /// Updates a partner's bank details.
  Future<Profile> updateProfileBankDetails(
    String profileId, {
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) async {
    final Map<String, dynamic> data = {
      'bank_name': bankName,
      'account_number': accountNumber,
      'account_name': accountName,
    };
    final response = await update('profiles', profileId, data);
    return Profile.fromJson(response);
  }

  /// Updates a transaction's status.
  Future<Transaction> updateTransactionStatus(
    String transactionId,
    TransactionStatus status,
  ) async {
    final Map<String, dynamic> data = {
      'status': status.value,
    };
    final response = await update('transactions', transactionId, data);
    return Transaction.fromJson(response);
  }

  /// Calls the public.get_partner_balance function via RPC.
  Future<double> getPartnerBalance(String partnerId) async {
    final response = await _client.rpc(
      'get_partner_balance',
      params: {'p_partner_id': partnerId},
    );
    return (response as num).toDouble();
  }

  /// Exposed client for real-time subscription
  SupabaseClient get client => _client;

  /// Fetches recent notifications for a user, sorted by created_at desc.
  Future<List<NotificationModel>> getNotifications(String userId) async {
    final response = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response)
        .map((json) => NotificationModel.fromJson(json))
        .toList();
  }

  /// Marks a specific notification as read.
  Future<NotificationModel> markNotificationRead(String id) async {
    final response = await update('notifications', id, {'read': true});
    return NotificationModel.fromJson(response);
  }

  /// Marks all notifications for a user as read.
  Future<void> markAllNotificationsRead(String userId) async {
    await _client
        .from('notifications')
        .update({'read': true})
        .eq('user_id', userId);
  }

  /// Updates the FCM token for a user profile.
  Future<Profile> updateFcmToken(String userId, String token) async {
    final response = await update('profiles', userId, {'fcm_token': token});
    return Profile.fromJson(response);
  }

  /// Fetches goals with optional company filter.
  Future<List<Goal>> getGoals({String? companyId}) async {
    final list = await getAll('goals', companyId: companyId);
    return list.map((json) => Goal.fromJson(json)).toList();
  }

  /// Inserts a new goal and returns it.
  Future<Goal> createGoal(Map<String, dynamic> data) async {
    final response = await insert('goals', data);
    return Goal.fromJson(response);
  }

  /// Invokes the database RPC function to create a new staff member with a
  /// temporary password. Returns a record containing the user ID and the
  /// plaintext temporary password so the admin can share it with the staff.

  Future<({String userId, String tempPassword})> inviteStaff({
    required String email,
    required String phone,
    required String fullName,
    required UserRole role,
    required String companyId,
  }) async {
    // Generate a readable temporary password (8 chars)
    final tempPassword = _generateTempPassword();

    // Invoke the postgres RPC function with the temp password
    final response = await _client.rpc(
      'invite_staff_member',
      params: {
        'p_email': email,
        'p_phone': phone,
        'p_name': fullName,
        'p_role': role.value,
        'p_company_id': companyId,
        'p_password': tempPassword,
      },
    );
    final userId = response as String;

    return (userId: userId, tempPassword: tempPassword);
  }

  /// Generates a cryptographically random 12-character temporary password.
  /// Contains 3 uppercase, 3 lowercase, 3 digits, and 3 special characters, shuffled.
  String _generateTempPassword() {
    final rand = Random.secure();
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnpqrstuvwxyz';
    const digits = '23456789';
    const special = '!@#\$%^&*';

    final chars = <String>[
      for (int i = 0; i < 3; i++) upper[rand.nextInt(upper.length)],
      for (int i = 0; i < 3; i++) lower[rand.nextInt(lower.length)],
      for (int i = 0; i < 3; i++) digits[rand.nextInt(digits.length)],
      for (int i = 0; i < 3; i++) special[rand.nextInt(special.length)],
    ]..shuffle(rand);

    return chars.join();
  }

  // ─── Document Engine Helpers ───

  /// Fetches documents with optional company and lead filters.
  Future<List<DocumentRecord>> getDocuments({String? companyId, String? leadId}) async {
    var query = _client.from('documents').select();
    if (companyId != null) {
      query = query.eq('company_id', companyId);
    }
    if (leadId != null) {
      query = query.eq('lead_id', leadId);
    }
    final response = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response)
        .map((json) => DocumentRecord.fromJson(json))
        .toList();
  }

  /// Inserts a new document record.
  Future<DocumentRecord> createDocument(Map<String, dynamic> data) async {
    final response = await insert('documents', data);
    return DocumentRecord.fromJson(response);
  }

  /// Deletes a document record.
  Future<void> deleteDocument(String id) async {
    await delete('documents', id);
  }

  // ─── Landing Page Helpers ───

  /// Fetches a landing page config by property ID.
  Future<Map<String, dynamic>?> getLandingPageByPropertyId(String propertyId) async {
    final response = await _client
        .from('landing_pages')
        .select()
        .eq('property_id', propertyId)
        .maybeSingle();
    return response;
  }

  /// Fetches a landing page config by slug.
  Future<Map<String, dynamic>?> getLandingPageBySlug(String companyId, String slug) async {
    final response = await _client
        .from('landing_pages')
        .select()
        .eq('company_id', companyId)
        .eq('slug', slug)
        .maybeSingle();
    return response;
  }

  /// Fetches a company by its custom domain using public view.
  Future<Company?> getCompanyByDomain(String domain) async {
    final response = await _client
        .from('companies_public_view')
        .select()
        .eq('custom_domain', domain)
        .maybeSingle();
    return response != null ? Company.fromJson(response) : null;
  }

  /// Fetches a landing page config by slug globally across any company.
  Future<Map<String, dynamic>?> getLandingPageBySlugGlobally(String slug) async {
    final response = await _client
        .from('landing_pages')
        .select()
        .eq('slug', slug)
        .limit(1)
        .maybeSingle();
    return response;
  }

  /// Fetches a property by company ID and landing page slug.
  Future<Property?> getPropertyByLpSlug(String companyId, String slug) async {
    final lp = await getLandingPageBySlug(companyId, slug);
    if (lp == null) return null;
    final propertyId = lp['property_id'] as String;
    return getProperty(propertyId);
  }

  /// Submits a lead captured from a landing page using the secure postgres RPC.
  Future<String> submitPublicLead({
    required String companyId,
    required String propertyId,
    required String buyerName,
    required String buyerPhone,
    String? buyerEmail,
    String? notes,
    required String consentText,
    String? ipAddress,
    String? userAgent,
    String? sourceLandingPageId,
  }) async {
    final response = await _client.rpc(
      'create_public_lead',
      params: {
        'p_company_id': companyId,
        'p_property_id': propertyId,
        'p_buyer_name': buyerName,
        'p_buyer_phone': buyerPhone,
        'p_buyer_email': buyerEmail,
        'p_notes': notes,
        'p_consent_text': consentText,
        'p_ip_address': ipAddress,
        'p_user_agent': userAgent,
        'p_source_landing_page_id': sourceLandingPageId,
      },
    );
    return response as String;
  }

  /// Increments the view count of a landing page.
  Future<void> incrementLandingPageView(String landingPageId) async {
    await _client.rpc(
      'increment_landing_page_view',
      params: {'p_landing_page_id': landingPageId},
    );
  }

  /// Fetches active variants for a landing page.
  Future<List<LandingPageVariant>> getLandingPageVariants(String landingPageId) async {
    final response = await _client
        .from('landing_page_variants')
        .select()
        .eq('landing_page_id', landingPageId)
        .eq('is_active', true);
    return List<Map<String, dynamic>>.from(response)
        .map((json) => LandingPageVariant.fromJson(json))
        .toList();
  }

  /// Records variant engagement securely via the database RPC.
  Future<void> recordVariantEngagement({
    required String variantId,
    required bool isLead,
  }) async {
    await _client.rpc(
      'record_variant_engagement',
      params: {
        'p_variant_id': variantId,
        'p_is_lead': isLead,
      },
    );
  }

  /// Logs an engagement signal for a lead and recalculates its intent score.
  Future<void> logLeadEngagement({
    required String leadId,
    required String signalType,
    required String signalValue,
  }) async {
    try {
      await _client.rpc(
        'log_lead_engagement',
        params: {
          'p_lead_id': leadId,
          'p_signal_type': signalType,
          'p_signal_value': signalValue,
        },
      );
    } catch (e) {
      // Ignore or log error to prevent breaking user flow
      debugPrint('Error logging lead engagement: $e');
    }
  }

  /// Fetches SLA metrics for a company using the database RPC.
  Future<Map<String, dynamic>> getCompanySlaStats(String companyId) async {
    try {
      final response = await _client.rpc(
        'get_company_sla_stats',
        params: {'p_company_id': companyId},
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      debugPrint('Error getting company SLA stats: $e');
      return {
        'total_leads': 0,
        'compliant_leads': 0,
        'compliance_rate': 100.0,
        'avg_response_time_seconds': 0.0,
        'overdue_leads': [],
        'agent_breakdown': [],
      };
    }
  }

  /// Bulk generates landing pages for a company. Returns the count of generated pages.
  Future<int> bulkGenerateLandingPages(String companyId) async {
    final response = await _client.rpc(
      'generate_landing_pages_for_company',
      params: {'p_company_id': companyId},
    );
    return response as int;
  }

  /// Fetches tasks for an assigned agent or company.
  Future<List<AgentTask>> getTasks({
    required String companyId,
    String? assignedTo,
    int page = 0,
    int pageSize = 25,
  }) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    try {
      dynamic query = _client.from('tasks').select().eq('company_id', companyId);
      if (assignedTo != null && assignedTo.isNotEmpty) {
        query = query.eq('assigned_to', assignedTo);
      }
      query = query.order('due_date', ascending: true).range(from, to);

      final response = await query;
      final list = response as List;
      return list.map((json) => AgentTask.fromJson(Map<String, dynamic>.from(json as Map))).toList();
    } catch (e) {
      debugPrint('SupabaseService list query failed (returning empty): $e');
      return [];
    }
  }

  // ==============================================================================
  // STAFF ATTENDANCE & ANTI-CHEAT CLOCK-IN/OUT
  // ==============================================================================

  /// Fetches today's active or latest attendance session for the specified user.
  Future<AttendanceRecord?> getTodayAttendance(String userId) async {
    try {
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final response = await _client
          .from('staff_attendance')
          .select('*, profiles:user_id(full_name, email, role)')
          .eq('user_id', userId)
          .eq('work_date', todayStr)
          .order('clock_in_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return AttendanceRecord.fromJson(Map<String, dynamic>.from(response as Map));
    } catch (e) {
      debugPrint('Error getting today attendance: $e');
      return null;
    }
  }

  /// Clocks in staff member for duty.
  Future<AttendanceRecord> clockInStaff({
    required String userId,
    required String companyId,
    required String workMode,
    String? propertyId,
    String? propertyName,
    double? lat,
    double? lng,
    double? locationLat,
    double? locationLng,
    String? locationName,
  }) async {
    final finalLat = locationLat ?? lat;
    final finalLng = locationLng ?? lng;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final payload = {
      'user_id': userId,
      'company_id': companyId,
      'work_date': todayStr,
      'work_mode': workMode,
      'status': 'clocked_in',
      if (propertyId != null && propertyId.isNotEmpty) 'property_id': propertyId,
      if (propertyName != null && propertyName.isNotEmpty) 'property_name': propertyName,
      if (finalLat != null) 'location_lat': finalLat,
      if (finalLng != null) 'location_lng': finalLng,
      if (locationName != null && locationName.isNotEmpty) 'location_name': locationName,
    };

    final response = await _client
        .from('staff_attendance')
        .insert(payload)
        .select('*, profiles:user_id(full_name, email, role)')
        .single();

    return AttendanceRecord.fromJson(Map<String, dynamic>.from(response as Map));
  }

  /// Clocks out staff member and updates accomplishment notes and coordinates.
  Future<AttendanceRecord> clockOutStaff({
    String? attendanceId,
    String? sessionId,
    required String notes,
    double? lat,
    double? lng,
    double? clockOutLat,
    double? clockOutLng,
    String? locationName,
    String? clockOutLocationName,
  }) async {
    final idToUpdate = sessionId ?? attendanceId!;
    final finalLat = clockOutLat ?? lat;
    final finalLng = clockOutLng ?? lng;
    final finalLocName = clockOutLocationName ?? locationName;

    final payload = {
      'clock_out_at': DateTime.now().toIso8601String(),
      'status': 'clocked_out',
      'notes': notes,
      if (finalLat != null) 'clock_out_lat': finalLat,
      if (finalLng != null) 'clock_out_lng': finalLng,
      if (finalLocName != null && finalLocName.isNotEmpty) 'clock_out_location_name': finalLocName,
      'updated_at': DateTime.now().toIso8601String(),
    };

    final response = await _client
        .from('staff_attendance')
        .update(payload)
        .eq('id', idToUpdate)
        .select('*, profiles:user_id(full_name, email, role)')
        .single();

    return AttendanceRecord.fromJson(Map<String, dynamic>.from(response as Map));
  }

  /// Fetches agency-wide staff attendance for a given calendar date.
  Future<List<AttendanceRecord>> getCompanyAttendanceForDate(String companyId, DateTime date) async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final response = await _client
          .from('staff_attendance')
          .select('*, profiles:user_id(full_name, email, role)')
          .eq('company_id', companyId)
          .eq('work_date', dateStr)
          .order('clock_in_at', ascending: true);

      final list = response as List;
      return list.map((json) => AttendanceRecord.fromJson(Map<String, dynamic>.from(json as Map))).toList();
    } catch (e) {
      debugPrint('Error getting company attendance for date: $e');
      return [];
    }
  }

  /// Fetches individual staff member's attendance history.
  Future<List<AttendanceRecord>> getStaffAttendanceHistory(String userId, {int limit = 30}) async {
    try {
      final response = await _client
          .from('staff_attendance')
          .select('*, profiles:user_id(full_name, email, role)')
          .eq('user_id', userId)
          .order('work_date', ascending: false)
          .order('clock_in_at', ascending: false)
          .limit(limit);

      final list = response as List;
      return list.map((json) => AttendanceRecord.fromJson(Map<String, dynamic>.from(json as Map))).toList();
    } catch (e) {
      debugPrint('Error getting staff attendance history: $e');
      return [];
    }
  }

  /// Fetches all staff members (marketers, managers, admins) for a company.
  Future<List<Profile>> getCompanyStaff(String companyId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('company_id', companyId)
          .inFilter('role', ['marketer', 'manager', 'admin'])
          .order('full_name', ascending: true);

      final list = response as List;
      return list.map((json) => Profile.fromJson(Map<String, dynamic>.from(json as Map))).toList();
    } catch (e) {
      debugPrint('Error getting company staff: $e');
      return [];
    }
  }

  // ─── Payment Plans & Installments ───

  /// Fetches all payment plans for a company with their associated milestones.
  Future<List<PaymentPlan>> getPaymentPlans(String companyId, {String? status}) async {
    try {
      var query = _client.from('payment_plans').select().eq('company_id', companyId);
      if (status != null) {
        query = query.eq('status', status);
      }
      final plansRes = await query.order('created_at', ascending: false);
      final plans = <PaymentPlan>[];

      for (final p in plansRes as List) {
        final planId = p['id'] as String;
        final milestonesRes = await _client
            .from('payment_milestones')
            .select()
            .eq('payment_plan_id', planId)
            .order('milestone_number', ascending: true);

        final milestones = (milestonesRes as List)
            .map((m) => PaymentMilestone.fromJson(m as Map<String, dynamic>))
            .toList();

        plans.add(PaymentPlan.fromJson(p as Map<String, dynamic>, milestones: milestones));
      }
      return plans;
    } catch (e) {
      debugPrint('getPaymentPlans error: $e');
      return [];
    }
  }

  /// Creates a new payment plan and inserts its generated milestones.
  Future<PaymentPlan> createPaymentPlan({
    required Map<String, dynamic> planData,
    required List<Map<String, dynamic>> milestonesData,
  }) async {
    final planRes = await _client.from('payment_plans').insert(planData).select().single();
    final planId = planRes['id'] as String;
    final companyId = planRes['company_id'] as String;

    final formattedMilestones = milestonesData.map((m) {
      return {
        ...m,
        'payment_plan_id': planId,
        'company_id': companyId,
      };
    }).toList();

    final milestonesRes = await _client
        .from('payment_milestones')
        .insert(formattedMilestones)
        .select()
        .order('milestone_number', ascending: true);

    final milestones = (milestonesRes as List)
        .map((m) => PaymentMilestone.fromJson(m as Map<String, dynamic>))
        .toList();

    return PaymentPlan.fromJson(planRes, milestones: milestones);
  }

  /// Logs a payment against a milestone.
  Future<PaymentMilestone> logMilestonePayment({
    required String milestoneId,
    required double amount,
    String? receiptNumber,
    String? paymentMethod,
    String? notes,
  }) async {
    final updateData = {
      'paid_amount': amount,
      'paid_at': DateTime.now().toIso8601String(),
      'status': 'paid',
      if (receiptNumber != null) 'receipt_number': receiptNumber,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (notes != null) 'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    };

    final res = await _client
        .from('payment_milestones')
        .update(updateData)
        .eq('id', milestoneId)
        .select()
        .single();

    return PaymentMilestone.fromJson(res);
  }

  /// Completes an inspection with on-site photo and GPS coordinates.
  Future<Inspection> completeInspectionWithProof({
    required String inspectionId,
    required String photoUrl,
    required double lat,
    required double lng,
    String? feedback,
    bool isVerified = false,
  }) async {
    final updateData = {
      'status': 'completed',
      'photo_url': photoUrl,
      'inspection_lat': lat,
      'inspection_lng': lng,
      'completed_at': DateTime.now().toIso8601String(),
      'client_feedback': feedback,
      'is_verified': isVerified,
    };

    final res = await _client
        .from('inspections')
        .update(updateData)
        .eq('id', inspectionId)
        .select()
        .single();

    return Inspection.fromJson(res);
  }
}





