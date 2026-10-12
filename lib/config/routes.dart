import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/auth_state.dart';
import 'package:scalewealthestate/screens/shells/admin_shell.dart';
import 'package:scalewealthestate/screens/shells/manager_shell.dart';
import 'package:scalewealthestate/screens/shells/marketer_shell.dart';
import 'package:scalewealthestate/screens/shells/partner_shell.dart';
import 'package:scalewealthestate/screens/shells/buyer_shell.dart';
import 'package:scalewealthestate/screens/manager/manager_dashboard_screen.dart';
import 'package:scalewealthestate/screens/manager/manager_team_screen.dart';
import 'package:scalewealthestate/screens/shared/daily_reports_screen.dart';
import 'package:scalewealthestate/screens/marketer/marketer_dashboard_screen.dart';
import 'package:scalewealthestate/screens/marketer/marketer_followups_screen.dart';
import 'package:scalewealthestate/screens/auth/login_screen.dart';
import 'package:scalewealthestate/screens/auth/signup_screen.dart';
import 'package:scalewealthestate/screens/auth/awaiting_approval_screen.dart';
import 'package:scalewealthestate/screens/auth/profile_completion_screen.dart';
import 'package:scalewealthestate/screens/auth/onboarding_screen.dart';
import 'package:scalewealthestate/screens/admin/company_profile_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_settings_screen.dart';
import 'package:scalewealthestate/screens/admin/billing_screen.dart';
import 'package:scalewealthestate/screens/platform/platform_dashboard_screen.dart';
import 'package:scalewealthestate/screens/auth/suspended_screen.dart';
import 'package:scalewealthestate/screens/admin/transaction_list_screen.dart';
import 'package:scalewealthestate/screens/admin/transaction_detail_screen.dart';
import 'package:scalewealthestate/screens/admin/inspection_schedule_screen.dart';
import 'package:scalewealthestate/screens/admin/message_templates_screen.dart';
import 'package:scalewealthestate/screens/shared/task_list_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_dashboard_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_properties_screen.dart';
import 'package:scalewealthestate/screens/admin/property_form_screen.dart';
import 'package:scalewealthestate/screens/shared/property_detail_screen.dart';
import 'package:scalewealthestate/screens/shared/notifications_screen.dart';
import 'package:scalewealthestate/screens/admin/partner_list_screen.dart';
import 'package:scalewealthestate/screens/admin/partner_detail_screen.dart';
import 'package:scalewealthestate/screens/partner/partner_profile_screen.dart';
import 'package:scalewealthestate/screens/partner/partner_properties_screen.dart';
import 'package:scalewealthestate/screens/admin/lead_list_screen.dart';
import 'package:scalewealthestate/screens/admin/lead_detail_screen.dart';
import 'package:scalewealthestate/screens/admin/manual_lead_screen.dart';
import 'package:scalewealthestate/screens/admin/lead_import_screen.dart';
import 'package:scalewealthestate/screens/admin/lead_export_screen.dart';
import 'package:scalewealthestate/screens/partner/partner_lead_screen.dart';
import 'package:scalewealthestate/screens/buyer/buyer_profile_screen.dart';
import 'package:scalewealthestate/screens/buyer/buyer_inspections_screen.dart';
import 'package:scalewealthestate/screens/buyer/book_inspection_screen.dart';
import 'package:scalewealthestate/screens/buyer/inspection_confirmation_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_inspections_screen.dart';
import 'package:scalewealthestate/screens/partner/partner_inspections_screen.dart';
import 'package:scalewealthestate/screens/partner/earnings_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_commissions_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_withdrawals_screen.dart';
import 'package:scalewealthestate/screens/admin/staff_invite_screen.dart';
import 'package:scalewealthestate/screens/partner/partner_dashboard_screen.dart';
import 'package:scalewealthestate/screens/buyer/buyer_home_screen.dart';
import 'package:scalewealthestate/screens/campaign/campaign_generator_screen.dart';
import 'package:scalewealthestate/screens/campaign/campaign_history_screen.dart';
import 'package:scalewealthestate/screens/admin/goal_setting_screen.dart';
import 'package:scalewealthestate/screens/admin/goal_detail_screen.dart';
import 'package:scalewealthestate/screens/admin/analytics_dashboard_screen.dart';
import 'package:scalewealthestate/screens/admin/block_performance_screen.dart';
import 'package:scalewealthestate/screens/admin/document_generator_screen.dart';
import 'package:scalewealthestate/screens/admin/document_preview_screen.dart';
import 'package:scalewealthestate/screens/admin/document_list_screen.dart';
import 'package:scalewealthestate/screens/shared/landing_page_screen.dart';
import 'package:scalewealthestate/screens/admin/subscription_screen.dart';
import 'package:scalewealthestate/screens/shared/bulk_messaging_screen.dart';
import 'package:scalewealthestate/screens/shared/not_found_screen.dart';
import 'package:scalewealthestate/screens/shared/terms_screen.dart';
import 'package:scalewealthestate/screens/shared/privacy_screen.dart';
import 'package:scalewealthestate/screens/shared/help_screen.dart';
import 'package:scalewealthestate/screens/shared/support_screen.dart';
import 'package:scalewealthestate/screens/auth/forgot_password_screen.dart';
import 'package:scalewealthestate/screens/admin/audit_logs_screen.dart';
import 'package:scalewealthestate/screens/admin/meta_leads_settings_screen.dart';
import 'package:scalewealthestate/screens/admin/lead_sourcing_screen.dart';
import 'package:scalewealthestate/screens/shared/system_status_screen.dart';
import 'package:scalewealthestate/screens/shared/changelog_screen.dart';
import 'package:scalewealthestate/screens/buyer/house_hunter_request_screen.dart';
import 'package:scalewealthestate/screens/partner/agent_demand_feed_screen.dart';
import 'package:scalewealthestate/screens/admin/staff_management_screen.dart';
import 'package:scalewealthestate/screens/admin/staff_detail_screen.dart';
import 'package:scalewealthestate/screens/admin/installment_plans_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_guide_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_sms_portal_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_email_portal_screen.dart';
import 'package:scalewealthestate/screens/admin/admin_training_manager_screen.dart';
import 'package:scalewealthestate/screens/shared/training_dashboard_screen.dart';
import 'package:scalewealthestate/screens/shared/training_material_detail_screen.dart';
import 'package:scalewealthestate/screens/shared/exam_take_screen.dart';
import 'package:scalewealthestate/screens/shared/simulator_play_screen.dart';
import 'package:scalewealthestate/screens/public/public_marketplace_screen.dart';
import 'package:scalewealthestate/screens/public/agency_showroom_screen.dart';



/// Navigation key for the root navigator (used by full-screen routes like auth).
final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Navigation keys for each role-based shell's nested navigator.
final _adminShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'admin');
final _managerShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'manager');
final _marketerShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'marketer');
final _partnerShellNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'partner');
final _buyerShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'buyer');

/// Listenable that notifies GoRouter when the AuthNotifier state changes.
class RouterRefreshListenable extends ChangeNotifier {
  RouterRefreshListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      notifyListeners();
    });
  }
}

/// Helper function to route authenticated users to their default dashboard.
String _getDefaultRouteForRole(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return '/admin/dashboard';
    case UserRole.manager:
      return '/manager/dashboard';
    case UserRole.marketer:
      return '/marketer/dashboard';
    case UserRole.platformAdmin:
      return '/platform/dashboard';
    case UserRole.partner:
      return '/partner/dashboard';
    case UserRole.buyer:
      return '/buyer/browse';
  }
}

/// Provider to store onboarding completion status
final onboardingCompletedProvider = Provider<bool>((ref) => false);

/// Provides the application's [GoRouter] instance via Riverpod.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: RouterRefreshListenable(ref),
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup' ||
          state.matchedLocation == '/onboarding' ||
          state.matchedLocation == '/forgot-password' ||
          state.matchedLocation.startsWith('/register/');
      final isAuthLoading = state.matchedLocation == '/auth-loading';

      // ── Capture and persist affiliate attribution parameter (?ref=...) ──
      final refCode = state.uri.queryParameters['ref'];
      if (refCode != null && refCode.isNotEmpty) {
        const FlutterSecureStorage().write(key: 'last_referral_code', value: refCode).ignore();
      }
      final propId = state.pathParameters['id'] ?? state.uri.queryParameters['property_id'];
      if (propId != null && propId.isNotEmpty) {
        const FlutterSecureStorage().write(key: 'last_referral_property_id', value: propId).ignore();
      }

      // ── While auth is loading on initial boot / login, show branded loading screen ──
      if (authState.isLoading && !authState.isAuthenticated) {
        // Don't redirect if already on the loading screen or on auth pages
        return (isAuthLoading || loggingIn) ? null : '/auth-loading';
      }

      // ── If loading just finished, redirect away from auth-loading ──
      if (isAuthLoading) {
        if (authState.isAuthenticated && authState.profile != null) {
          return _getDefaultRouteForRole(authState.profile!.role);
        }
        return '/';
      }

      // ── Redirect to login if not authenticated and trying to access private dashboard ──
      if (!authState.isAuthenticated) {
        final loc = state.matchedLocation;
        final isRoot = loc == '/';
        final isPropertyDetail = loc.startsWith('/properties/');
        final isLandingPage = loc.startsWith('/lp/');
        final isMarketplace = loc == '/marketplace';
        final isAgencyShowroom = loc.startsWith('/agency/');
        final isScaleMatch = loc.startsWith('/scalematch/');
        return (isRoot || loggingIn || isPropertyDetail || isLandingPage || isMarketplace || isAgencyShowroom || isScaleMatch) ? null : '/login';
      }

      final profile = authState.profile;
      if (profile == null) {
        return null;
      }

      // ── Redirect suspended accounts ──
      if (profile.status == PartnerStatus.suspended) {
        if (state.matchedLocation != '/suspended') {
          return '/suspended';
        }
        return null;
      }

      if (state.matchedLocation == '/suspended') {
        return _getDefaultRouteForRole(profile.role);
      }

      // ── Redirect pending approvals ──
      if (profile.role == UserRole.partner && profile.status == PartnerStatus.pending) {
        if (state.matchedLocation != '/partner/awaiting-approval') {
          return '/partner/awaiting-approval';
        }
        return null;
      }

      if (state.matchedLocation == '/partner/awaiting-approval') {
        return _getDefaultRouteForRole(profile.role);
      }

      // ── Redirect to profile completion if details are missing ──
      final needName = profile.fullName == null || profile.fullName!.isEmpty;
      final needPhone = profile.phone == null || profile.phone!.isEmpty;
      if ((needName || needPhone) && profile.role != UserRole.platformAdmin) {
        if (state.matchedLocation != '/profile-completion') {
          return '/profile-completion';
        }
        return null;
      }

      // If they are fully completed but on profile completion page, send them to dashboard
      if (state.matchedLocation == '/profile-completion') {
        return _getDefaultRouteForRole(profile.role);
      }

       // ── If already logged in, prevent going to auth screens ──
      if (loggingIn) {
        return _getDefaultRouteForRole(profile.role);
      }

      // ── Guard role-based paths ──
      final location = state.matchedLocation;
      if (location.startsWith('/platform') && profile.role != UserRole.platformAdmin) {
        return _getDefaultRouteForRole(profile.role);
      }
      if (location.startsWith('/admin')) {
        if (profile.role == UserRole.platformAdmin && (location == '/admin/dashboard' || location == '/admin')) {
          return '/platform/dashboard';
        }
        final isAdminOrPlatform = profile.role == UserRole.admin || profile.role == UserRole.platformAdmin;
        final isManagerBilling = profile.role == UserRole.manager && location == '/admin/billing';
        if (!isAdminOrPlatform && !isManagerBilling) {
          return _getDefaultRouteForRole(profile.role);
        }
      }
      if (location.startsWith('/manager') && profile.role != UserRole.manager) {
        return _getDefaultRouteForRole(profile.role);
      }
      if (location.startsWith('/marketer') && profile.role != UserRole.marketer) {
        return _getDefaultRouteForRole(profile.role);
      }
      if (location.startsWith('/partner') && profile.role != UserRole.partner) {
        return _getDefaultRouteForRole(profile.role);
      }
      if (location.startsWith('/buyer') && profile.role != UserRole.buyer) {
        return _getDefaultRouteForRole(profile.role);
      }
      // ── /settings is admin-only (not under the /admin prefix) ──
      if (location == '/settings' &&
          profile.role != UserRole.admin &&
          profile.role != UserRole.platformAdmin) {
        return _getDefaultRouteForRole(profile.role);
      }

      return null;
    },
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      // ── System & Utility routes ──────────────────────────────────────
      GoRoute(
        path: '/terms',
        name: 'terms',
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: '/privacy',
        name: 'privacy',
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: '/help',
        name: 'help',
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: '/support',
        name: 'support',
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/admin/audit-logs',
        name: 'adminAuditLogs',
        builder: (context, state) => const AuditLogsScreen(),
      ),
      GoRoute(
        path: '/status',
        name: 'systemStatus',
        builder: (context, state) => const SystemStatusScreen(),
      ),
      GoRoute(
        path: '/changelog',
        name: 'changelog',
        builder: (context, state) => const ChangelogScreen(),
      ),
      GoRoute(
        path: '/scalematch/requests',
        name: 'scaleMatchRequests',
        builder: (context, state) => const HouseHunterRequestScreen(),
      ),
      GoRoute(
        path: '/scalematch/demand-feed',
        name: 'scaleMatchDemandFeed',
        builder: (context, state) => const AgentDemandFeedScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'rootMarketplace',
        builder: (context, state) => const PublicMarketplaceScreen(),
      ),
      GoRoute(
        path: '/marketplace',
        name: 'publicMarketplace',
        builder: (context, state) => const PublicMarketplaceScreen(),
      ),
      GoRoute(
        path: '/agency/:slug',
        name: 'agencyShowroom',
        builder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return AgencyShowroomScreen(slugOrId: slug);
        },
      ),

      // ── Auth routes (no shell) ──────────────────────────────────────────
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth-loading',
        name: 'authLoading',
        builder: (context, state) => const _AuthLoadingScreen(),
      ),
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) {
          final email = state.uri.queryParameters['email'];
          return SignupScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: '/register/agency',
        name: 'registerAgency',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/register/staff',
        name: 'registerStaff',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/register/partner',
        name: 'registerPartner',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/register/buyer',
        name: 'registerBuyer',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/admin/subscriptions',
        name: 'adminSubscriptions',
        builder: (context, state) => const SubscriptionScreen(),
      ),
      GoRoute(
        path: '/admin/meta-leads',
        name: 'adminMetaLeads',
        builder: (context, state) => const MetaLeadsSettingsScreen(),
      ),
      GoRoute(
        path: '/admin/lead-sourcing',
        name: 'adminLeadSourcing',
        builder: (context, state) => const LeadSourcingScreen(),
      ),
      GoRoute(
        path: '/messaging/bulk',
        name: 'bulkMessaging',
        builder: (context, state) => const BulkMessagingScreen(),
      ),
      GoRoute(
        path: '/academy',
        name: 'academy',
        builder: (context, state) => const TrainingDashboardScreen(),
      ),
      GoRoute(
        path: '/training',
        name: 'trainingDashboard',
        builder: (context, state) => const TrainingDashboardScreen(),
      ),
      GoRoute(
        path: '/training/manage',
        name: 'trainingManage',
        builder: (context, state) => const AdminTrainingManagerScreen(),
      ),
      GoRoute(
        path: '/training/material/:id',
        name: 'trainingMaterialDetail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return TrainingMaterialDetailScreen(materialId: id);
        },
      ),
      GoRoute(
        path: '/training/simulator/:id',
        name: 'trainingSimulatorPlay',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return SimulatorPlayScreen(simulatorId: id);
        },
      ),
      GoRoute(
        path: '/training/exam/:id',
        name: 'trainingExamTake',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ExamTakeScreen(examId: id);
        },
      ),
      GoRoute(
        path: '/partner/awaiting-approval',
        name: 'awaitingApproval',
        builder: (context, state) => const AwaitingApprovalScreen(),
      ),
      GoRoute(
        path: '/profile-completion',
        name: 'profileCompletion',
        builder: (context, state) => const ProfileCompletionScreen(),
      ),
      GoRoute(
        path: '/suspended',
        name: 'suspended',
        builder: (context, state) => const SuspendedScreen(),
      ),
      GoRoute(
        path: '/platform/dashboard',
        name: 'platformDashboard',
        builder: (context, state) => const PlatformDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/company-profile',
        name: 'adminCompanyProfile',
        builder: (context, state) => const CompanyProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const AdminSettingsScreen(),
      ),
      GoRoute(
        path: '/admin/settings',
        name: 'adminSettings',
        builder: (context, state) => const AdminSettingsScreen(),
      ),
      GoRoute(
        path: '/admin/billing',
        name: 'adminBilling',
        builder: (context, state) => const BillingScreen(),
      ),
      GoRoute(
        path: '/partner/profile',
        name: 'partnerProfile',
        builder: (context, state) => const PartnerProfileScreen(),
      ),
      GoRoute(
        path: '/properties/:id',
        name: 'propertyDetail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final refCode = state.uri.queryParameters['ref'];
          final campId = state.uri.queryParameters['camp'];
          return PropertyDetailScreen(
            propertyId: id,
            referralCode: refCode,
            campaignId: campId,
          );
        },
      ),
      GoRoute(
        path: '/lp/:id',
        name: 'landingPage',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final refCode = state.uri.queryParameters['ref'];
          final campId = state.uri.queryParameters['camp'];
          return LandingPageScreen(
            propertyId: id,
            referralCode: refCode,
            campaignId: campId,
          );
        },
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/admin/inspections',
        name: 'adminInspections',
        builder: (context, state) => const AdminInspectionsScreen(),
        routes: [
          GoRoute(
            path: 'calendar',
            name: 'adminInspectionsCalendar',
            builder: (context, state) => const InspectionScheduleScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/admin/commissions',
        name: 'adminCommissions',
        builder: (context, state) => const AdminCommissionsScreen(),
      ),
      GoRoute(
        path: '/admin/transactions',
        name: 'adminTransactions',
        builder: (context, state) => const TransactionListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            name: 'adminTransactionDetail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return TransactionDetailScreen(transactionId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/manager/transactions',
        name: 'managerTransactions',
        builder: (context, state) => const TransactionListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            name: 'managerTransactionDetail',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return TransactionDetailScreen(transactionId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/admin/withdrawals',
        name: 'adminWithdrawals',
        builder: (context, state) => const AdminWithdrawalsScreen(),
      ),
      GoRoute(
        path: '/admin/invite-staff',
        name: 'adminInviteStaff',
        builder: (context, state) => const StaffInviteScreen(),
      ),
      GoRoute(
        path: '/admin/staff',
        name: 'adminStaff',
        builder: (context, state) => const StaffManagementScreen(),
      ),
      GoRoute(
        path: '/admin/staff/:id',
        name: 'staffDetail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return StaffDetailScreen(staffId: id);
        },
      ),
      GoRoute(
        path: '/admin/installments',
        name: 'adminInstallments',
        builder: (context, state) => const InstallmentPlansScreen(),
      ),
      GoRoute(
        path: '/admin/guide',
        name: 'adminGuide',
        builder: (context, state) => const AdminGuideScreen(),
      ),
      GoRoute(
        path: '/admin/sms-portal',
        name: 'adminSmsPortal',
        builder: (context, state) => const AdminSmsPortalScreen(),
      ),
      GoRoute(
        path: '/admin/email-portal',
        name: 'adminEmailPortal',
        builder: (context, state) => const AdminEmailPortalScreen(),
      ),
      GoRoute(
        path: '/admin/reports',
        name: 'adminReports',
        builder: (context, state) => const DailyReportsScreen(),
      ),
      GoRoute(
        path: '/admin/templates',
        name: 'adminTemplates',
        builder: (context, state) => const MessageTemplatesScreen(),
      ),
      GoRoute(
        path: '/admin/tasks',
        name: 'adminTasks',
        builder: (context, state) => const TaskListScreen(),
      ),
      GoRoute(
        path: '/admin/documents',
        name: 'adminDocuments',
        builder: (context, state) => const DocumentListScreen(),
      ),
      GoRoute(
        path: '/admin/documents/generate',
        name: 'adminDocumentGenerate',
        builder: (context, state) {
          final leadId = state.uri.queryParameters['leadId']!;
          return DocumentGeneratorScreen(leadId: leadId);
        },
      ),
      GoRoute(
        path: '/admin/documents/preview',
        name: 'adminDocumentPreview',
        builder: (context, state) {
          final url = state.uri.queryParameters['url']!;
          final title = state.uri.queryParameters['title']!;
          return DocumentPreviewScreen(fileUrl: url, title: title);
        },
      ),
      GoRoute(
        path: '/admin/campaigns',
        name: 'adminCampaigns',
        builder: (context, state) => const CampaignHistoryScreen(),
      ),
      GoRoute(
        path: '/admin/campaigns/generator',
        name: 'adminCampaignGenerator',
        builder: (context, state) {
          final propId = state.uri.queryParameters['propertyId'];
          return CampaignGeneratorScreen(propertyId: propId);
        },
      ),
      GoRoute(
        path: '/admin/campaigns/performance',
        name: 'adminCampaignPerformance',
        builder: (context, state) => const BlockPerformanceScreen(),
      ),
      GoRoute(
        path: '/admin/goals',
        name: 'adminGoals',
        builder: (context, state) => const GoalSettingScreen(),
      ),
      GoRoute(
        path: '/admin/goals/:id',
        name: 'adminGoalDetail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return GoalDetailScreen(goalId: id);
        },
      ),
      GoRoute(
        path: '/admin/analytics',
        name: 'adminAnalytics',
        builder: (context, state) => const AnalyticsDashboardScreen(),
      ),
      GoRoute(
        path: '/manager/analytics',
        name: 'managerAnalytics',
        builder: (context, state) => const AnalyticsDashboardScreen(),
      ),

      GoRoute(
        path: '/manager/campaigns',
        name: 'managerCampaigns',
        builder: (context, state) => const CampaignHistoryScreen(),
      ),
      GoRoute(
        path: '/manager/campaigns/generator',
        name: 'managerCampaignGenerator',
        builder: (context, state) {
          final propId = state.uri.queryParameters['propertyId'];
          return CampaignGeneratorScreen(propertyId: propId);
        },
      ),
      GoRoute(
        path: '/manager/goals',
        name: 'managerGoals',
        builder: (context, state) => const GoalSettingScreen(),
      ),
      GoRoute(
        path: '/manager/goals/:id',
        name: 'managerGoalDetail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return GoalDetailScreen(goalId: id);
        },
      ),

      GoRoute(
        path: '/marketer/campaigns/generator',
        name: 'marketerCampaignGenerator',
        builder: (context, state) {
          final propId = state.uri.queryParameters['propertyId'];
          return CampaignGeneratorScreen(propertyId: propId);
        },
      ),
      GoRoute(
        path: '/marketer/campaigns',
        name: 'marketerCampaigns',
        builder: (context, state) => const CampaignHistoryScreen(),
      ),
      GoRoute(
        path: '/partner/inspections',
        name: 'partnerInspections',
        builder: (context, state) => const PartnerInspectionsScreen(),
      ),


      // ── Admin shell ─────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AdminShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _adminShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/admin/dashboard',
                name: 'adminDashboard',
                builder: (context, state) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/properties',
                name: 'adminProperties',
                builder: (context, state) => const AdminPropertiesScreen(),
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'adminPropertyAdd',
                    builder: (context, state) => const PropertyFormScreen(),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    name: 'adminPropertyEdit',
                    builder: (context, state) => PropertyFormScreen(
                      propertyId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/partners',
                name: 'adminPartners',
                builder: (context, state) => const PartnerListScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    name: 'adminPartnerDetail',
                    builder: (context, state) => PartnerDetailScreen(
                      partnerId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/leads',
                name: 'adminLeads',
                builder: (context, state) {
                  final stage = state.uri.queryParameters['stage'];
                  return LeadListScreen(initialStageFilter: stage);
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'adminLeadAdd',
                    builder: (context, state) => const ManualLeadScreen(),
                  ),
                  GoRoute(
                    path: 'import',
                    name: 'adminLeadImport',
                    builder: (context, state) => const LeadImportScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    name: 'adminLeadExport',
                    builder: (context, state) => const LeadExportScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'adminLeadDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return LeadDetailScreen(leadId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ── Manager shell ────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ManagerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _managerShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/manager/dashboard',
                name: 'managerDashboard',
                builder: (context, state) => const ManagerDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/team',
                name: 'managerTeam',
                builder: (context, state) => const ManagerTeamScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/leads',
                name: 'managerLeads',
                builder: (context, state) {
                  final stage = state.uri.queryParameters['stage'];
                  return LeadListScreen(initialStageFilter: stage);
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'managerLeadAdd',
                    builder: (context, state) => const ManualLeadScreen(),
                  ),
                  GoRoute(
                    path: 'import',
                    name: 'managerLeadImport',
                    builder: (context, state) => const LeadImportScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    name: 'managerLeadExport',
                    builder: (context, state) => const LeadExportScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'managerLeadDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return LeadDetailScreen(leadId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manager/reports',
                name: 'managerReports',
                builder: (context, state) => const DailyReportsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Marketer shell ───────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MarketerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _marketerShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/marketer/dashboard',
                name: 'marketerDashboard',
                builder: (context, state) => const MarketerDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/marketer/leads',
                name: 'marketerLeads',
                builder: (context, state) {
                  final stage = state.uri.queryParameters['stage'];
                  return LeadListScreen(initialStageFilter: stage);
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'marketerLeadAdd',
                    builder: (context, state) => const ManualLeadScreen(),
                  ),
                  GoRoute(
                    path: 'import',
                    name: 'marketerLeadImport',
                    builder: (context, state) => const LeadImportScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    name: 'marketerLeadExport',
                    builder: (context, state) => const LeadExportScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'marketerLeadDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return LeadDetailScreen(leadId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/marketer/followups',
                name: 'marketerFollowups',
                builder: (context, state) => const MarketerFollowupsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Partner shell ───────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            PartnerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _partnerShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/partner/dashboard',
                name: 'partnerDashboard',
                builder: (context, state) => const PartnerDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/partner/properties',
                name: 'partnerProperties',
                builder: (context, state) => const PartnerPropertiesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/partner/leads',
                name: 'partnerLeads',
                builder: (context, state) {
                  final stage = state.uri.queryParameters['stage'];
                  return PartnerLeadScreen(initialStageFilter: stage);
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'partnerLeadAdd',
                    builder: (context, state) => const ManualLeadScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/partner/earnings',
                name: 'partnerEarnings',
                builder: (context, state) => const EarningsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Buyer shell ─────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            BuyerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _buyerShellNavigatorKey,
            routes: [
              GoRoute(
                path: '/buyer/browse',
                name: 'buyerBrowse',
                builder: (context, state) => const BuyerHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/buyer/find-house',
                name: 'buyerFindHouse',
                builder: (context, state) => const HouseHunterRequestScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/buyer/inspections',
                name: 'buyerInspections',
                builder: (context, state) => const BuyerInspectionsScreen(),
                routes: [
                  GoRoute(
                    path: 'book',
                    name: 'buyerInspectionBook',
                    builder: (context, state) {
                      final propertyId = state.uri.queryParameters['propertyId']!;
                      return BookInspectionScreen(propertyId: propertyId);
                    },
                  ),
                  GoRoute(
                    path: 'confirm',
                    name: 'buyerInspectionConfirm',
                    builder: (context, state) {
                      final date = state.uri.queryParameters['date']!;
                      final time = state.uri.queryParameters['time']!;
                      final propTitle = state.uri.queryParameters['propTitle']!;
                      return InspectionConfirmationScreen(
                        date: date,
                        time: time,
                        propTitle: propTitle,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/buyer/profile',
                name: 'buyerProfile',
                builder: (context, state) => const BuyerProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Premium branded loading screen shown during auth state transitions.
/// Prevents the blank screen that users see when logging in, with auto-recovery.
class _AuthLoadingScreen extends ConsumerStatefulWidget {
  const _AuthLoadingScreen();

  @override
  ConsumerState<_AuthLoadingScreen> createState() => _AuthLoadingScreenState();
}

class _AuthLoadingScreenState extends ConsumerState<_AuthLoadingScreen> {
  @override
  void initState() {
    super.initState();
    // Safety auto-redirect fallback so user is NEVER stuck on loading screen
    Future.delayed(const Duration(milliseconds: 5000), () {
      if (mounted) {
        final authState = ref.read(authProvider);
        if (authState.isAuthenticated && authState.profile != null) {
          context.go(_getDefaultRouteForRole(authState.profile!.role));
        } else if (!authState.isLoading) {
          context.go('/login');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isLoading) {
        if (next.isAuthenticated && next.profile != null) {
          context.go(_getDefaultRouteForRole(next.profile!.role));
        } else {
          context.go('/login');
        }
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Animated Logo ──
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Opacity(opacity: value, child: child),
                );
              },
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF34D399)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.business_rounded, color: Colors.white, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // ── Loading indicator ──
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
              ),
            ),
            const SizedBox(height: 20),

            // ── Status text ──
            Text(
              'Signing you in…',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),

            // ── Manual escape hatch ──
            TextButton(
              onPressed: () => context.go('/login'),
              child: Text(
                'Taking too long? Tap to Login',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.5),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
