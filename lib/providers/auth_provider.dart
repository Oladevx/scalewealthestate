import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/providers/auth_state.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';


/// Riverpod NotifierProvider for authentication state management.
final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});

class AuthNotifier extends Notifier<AuthState> {
  late SupabaseService _supabaseService;
  final sb.SupabaseClient _client = SupabaseConfig.client;
  StreamSubscription<sb.AuthState>? _authSubscription;

  /// Tracks the currently running profile fetch to prevent duplicate concurrent
  /// fetches (the root cause of the blank-screen-on-login bug).
  Completer<void>? _activeFetch;

  @override
  AuthState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    _initialize();

    // Register cleanup callback on provider dispose
    ref.onDispose(() {
      _authSubscription?.cancel();
    });

    return const AuthState();
  }

  void _initialize() {
    Future.microtask(() {
      // Check current session immediately on startup
      final currentSession = _client.auth.currentSession;
      if (currentSession != null) {
        _fetchProfile(currentSession.user.id);
      }

      // Listen to subsequent auth changes
      _authSubscription = _client.auth.onAuthStateChange.listen((data) async {
        final session = data.session;
        if (session != null) {
          // If a fetch is already running for this user, just wait for it.
          if (_activeFetch != null && !_activeFetch!.isCompleted) {
            await _activeFetch!.future;
            return;
          }
          // Only fetch if we don't already have this user's profile loaded.
          if (state.profile?.id != session.user.id) {
            await _fetchProfile(session.user.id);
          }
        } else {
          state = const AuthState(isAuthenticated: false);
        }
      });
    });
  }

  String _normalizeDbSubscriptionTier(String? rawTier) {
    switch (rawTier) {
      case 'growth':
      case 'enterprise':
      case 'basic':
        return rawTier!;
      default:
        return 'basic';
    }
  }

  /// Creates a dedicated company for an admin user, handling RLS fallback if needed.
  Future<Company?> _createDedicatedCompanyForAdmin({
    required String userId,
    required String companyName,
    String? rawTier,
  }) async {
    final safeTier = _normalizeDbSubscriptionTier(rawTier);
    final payload = {
      'name': companyName,
      'subscription_tier': safeTier,
      'subscription_status': 'trialing',
    };
    try {
      final inserted = await _supabaseService.insert('companies', payload);
      return Company.fromJson(inserted);
    } catch (_) {
      try {
        await _supabaseService.update('profiles', userId, {'role': 'platform_admin'});
        final inserted = await _supabaseService.insert('companies', payload);
        await _supabaseService.update('profiles', userId, {
          'role': 'admin',
          'company_id': inserted['id'],
        });
        return Company.fromJson(inserted);
      } catch (e) {
        debugPrint('Failed to create dedicated company for admin: $e');
        try {
          await _supabaseService.update('profiles', userId, {'role': 'admin'});
        } catch (_) {}
        return null;
      }
    }
  }

  /// Fetches the user profile, guarded by [_activeFetch] to prevent duplicates.
  Future<void> _fetchProfile(String userId, {bool showLoading = true}) async {
    if (_activeFetch != null && !_activeFetch!.isCompleted) {
      await _activeFetch!.future;
      return;
    }

    final completer = Completer<void>();
    _activeFetch = completer;

    if (showLoading && !state.isAuthenticated) {
      state = state.copyWith(isLoading: true);
    }

    try {
      Profile? profile;
      Company? company;

      for (int i = 0; i < 2; i++) {
        try {
          profile = await _supabaseService.getProfile(userId);
          if (profile != null) break;
        } catch (e) {
          debugPrint('AuthNotifier._fetchProfile retry $i error: $e');
        }
        await Future.delayed(Duration(milliseconds: 300 * (i + 1)));
      }

      // If profile does not exist in public.profiles, create it dynamically
      if (profile == null) {
        final currentUser = _client.auth.currentUser;
        if (currentUser != null) {
          final meta = currentUser.userMetadata ?? {};
          final fullNameStr = meta['full_name'] as String? ?? currentUser.email?.split('@').first ?? 'User';
          final roleStr = meta['role'] as String? ?? 'buyer';
          var companyIdStr = meta['company_id'] as String?;
          final createCompanyName = meta['create_company_name'] as String?;

          if (companyIdStr == null && createCompanyName != null && createCompanyName.isNotEmpty) {
            try {
              final newCompanyData = {
                'name': createCompanyName,
                'subscription_tier': _normalizeDbSubscriptionTier(
                  meta['create_subscription_tier'] as String?,
                ),
              };
              final insertedComp = await _supabaseService.insert('companies', newCompanyData);
              companyIdStr = insertedComp['id'] as String;
              company = Company.fromJson(insertedComp);
            } catch (e) {
              debugPrint('Failed to auto-create company: $e');
            }
          }

          final phoneStr = meta['phone'] as String?;

          // Mirror the DB signup trigger (handle_new_user) status rules so this
          // fallback never self-approves roles that should wait for approval.
          final status = roleStr == 'partner' ? 'pending' : 'approved';

          final newProfileData = {
            'id': userId,
            'email': currentUser.email,
            'full_name': fullNameStr,
            'role': roleStr,
            'status': status,
            'phone': ?phoneStr,
            'company_id': ?companyIdStr,
            'created_at': DateTime.now().toIso8601String(),
          };

          try {
            final insertedProf = await _supabaseService.insert('profiles', newProfileData);
            profile = Profile.fromJson(insertedProf);
          } catch (e) {
            debugPrint('Error inserting profile fallback: $e');
            profile = await _supabaseService.getProfile(userId);
          }
        }
      }

      if (profile != null) {
        var resolvedProfile = profile;
        if (resolvedProfile.companyId == null) {
          final currentUser = _client.auth.currentUser;
          final meta = currentUser?.userMetadata ?? {};
          var companyIdStr = meta['company_id'] as String?;
          final createCompanyName = meta['create_company_name'] as String?;

          if (companyIdStr == null &&
              (resolvedProfile.role == UserRole.admin ||
                  (createCompanyName != null && createCompanyName.isNotEmpty))) {
            final targetAgencyName = (createCompanyName != null && createCompanyName.trim().isNotEmpty)
                ? createCompanyName.trim()
                : '${resolvedProfile.fullName ?? 'My'} Agency';
            final createdComp = await _createDedicatedCompanyForAdmin(
              userId: resolvedProfile.id,
              companyName: targetAgencyName,
              rawTier: meta['create_subscription_tier'] as String?,
            );
            if (createdComp != null) {
              company = createdComp;
              companyIdStr = createdComp.id;
            }
          } else if (companyIdStr == null || companyIdStr.isEmpty) {
            // Only non-admin roles (buyers/partners without an explicit company) fall back to public companies
            try {
              final publicCompanies = await _supabaseService.getCompanies();
              if (publicCompanies.isNotEmpty) {
                companyIdStr = publicCompanies.first.id;
                company = publicCompanies.first;
              }
            } catch (_) {}
          }

          if (companyIdStr != null && companyIdStr.isNotEmpty) {
            try {
              await _supabaseService.update('profiles', resolvedProfile.id, {
                'company_id': companyIdStr,
              });
              resolvedProfile = resolvedProfile.copyWith(companyId: companyIdStr);
            } catch (e) {
              debugPrint('Failed to link company_id to profile: $e');
            }
          }
        }

        if (company == null && resolvedProfile.companyId != null) {
          try {
            company = await _supabaseService.getCompany(resolvedProfile.companyId!);
          } catch (_) {}
        }

        state = AuthState(
          profile: resolvedProfile,
          company: company,
          isAuthenticated: true,
          isLoading: false,
        );
        return;
      }

      state = const AuthState(
        errorMessage: 'User profile could not be loaded. Please try again.',
        isAuthenticated: false,
        isLoading: false,
      );
    } catch (e) {
      state = AuthState(
        errorMessage: e.toString(),
        isAuthenticated: false,
        isLoading: false,
      );
    } finally {
      completer.complete();
    }
  }

  /// Logs in a user with email and password.
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) {
        await _fetchProfile(response.user!.id);
        return state.isAuthenticated;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid email or password.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AuthException: ', ''),
      );
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    String? companyId,
    String? createCompanyName,
    String? createSubscriptionTier,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'role': role.value,
          'company_id': ?companyId,
          'create_company_name': ?createCompanyName,
          'create_subscription_tier': createSubscriptionTier != null
              ? _normalizeDbSubscriptionTier(createSubscriptionTier)
              : null,
        },
      );
      if (response.user != null) {
        await _fetchProfile(response.user!.id);
        if (!state.isAuthenticated) {
          state = state.copyWith(
            isLoading: false,
            errorMessage: 'Account created. Please check your email or log in.',
          );
        }
        return true;
      }
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: e.toString().replaceFirst('AuthException: ', ''),
      );
      return false;
    }
  }

  /// Signs out the current user and clears the state.
  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      await _client.auth.signOut();
    } catch (_) {}
    state = const AuthState(isAuthenticated: false);
  }

  /// Refreshes the current user's profile from the database.
  Future<void> refreshProfile() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser != null) {
      await _fetchProfile(currentUser.id, showLoading: false);
    }
  }

  /// Updates the profile (name, phone, avatar, bank details) for the currently authenticated user.
  Future<bool> updateProfile({
    required String fullName,
    required String phone,
    String? bankName,
    String? accountNumber,
    String? accountName,
    Uint8List? avatarBytes,
    String? avatarName,
  }) async {
    final profile = state.profile;
    if (profile == null) return false;

    try {
      String? newAvatarUrl = profile.avatarUrl;

      if (avatarBytes != null && avatarName != null) {
        final ext = avatarName.split('.').last;
        final path = 'avatars/${profile.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
        newAvatarUrl = await _supabaseService.uploadFile(
          'company-assets',
          path,
          avatarBytes,
          mimeType: 'image/$ext',
        );
      }

      final updateMap = <String, dynamic>{
        'full_name': fullName,
        'phone': phone,
        'avatar_url': newAvatarUrl,
      };

      if (bankName != null) updateMap['bank_name'] = bankName;
      if (accountNumber != null) updateMap['account_number'] = accountNumber;
      if (accountName != null) updateMap['account_name'] = accountName;

      final updatedData = await _supabaseService.update('profiles', profile.id, updateMap);

      state = state.copyWith(
        profile: Profile.fromJson(updatedData),
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  /// Refreshes only the company details in the authentication state.
  Future<void> refreshCompany() async {
    final profile = state.profile;
    if (profile != null && profile.companyId != null) {
      final company = await _supabaseService.getCompany(profile.companyId!);
      state = state.copyWith(company: company);
    }
  }

  /// Alias for refreshProfile
  Future<void> loadCurrentUser() async {
    await refreshProfile();
  }
}
