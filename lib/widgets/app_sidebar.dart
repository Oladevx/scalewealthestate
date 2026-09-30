import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/company_provider.dart';

class NavCategory {
  final String title;
  final List<NavItem> items;
  const NavCategory({required this.title, required this.items});
}

class NavItem {
  final String label;
  final IconData icon;
  final String route;
  const NavItem({required this.label, required this.icon, required this.route});
}

class AppSidebar extends ConsumerWidget {
  final Widget body;
  const AppSidebar({super.key, required this.body});

  static const List<NavCategory> _categories = [
    NavCategory(
      title: 'INVENTORY & ESTATES',
      items: [
        NavItem(label: 'Dashboard', icon: Icons.dashboard_outlined, route: '/admin/dashboard'),
        NavItem(label: 'Properties & Plots', icon: Icons.home_work_outlined, route: '/admin/properties'),
        NavItem(label: 'Agency Branding', icon: Icons.business_outlined, route: '/admin/company-profile'),
        NavItem(label: 'Public Marketplace', icon: Icons.storefront_outlined, route: '/marketplace'),
        NavItem(label: 'Operations Guide', icon: Icons.menu_book_outlined, route: '/admin/guide'),
      ],
    ),
    NavCategory(
      title: 'PIPELINE & DEALS',
      items: [
        NavItem(label: 'Leads CRM', icon: Icons.assignment_outlined, route: '/admin/leads'),
        NavItem(label: 'Inspections Hub', icon: Icons.calendar_today_outlined, route: '/admin/inspections'),
        NavItem(label: 'Inspection Calendar', icon: Icons.calendar_month_outlined, route: '/admin/inspections/calendar'),
        NavItem(label: 'Legal Documents', icon: Icons.description_outlined, route: '/admin/documents'),
        NavItem(label: 'SMS Broadcast (SmartSMS)', icon: Icons.sms_outlined, route: '/admin/sms-portal'),
        NavItem(label: 'Email Campaigns', icon: Icons.mail_outline, route: '/admin/email-portal'),
        NavItem(label: 'AI Ad Campaigns', icon: Icons.campaign_outlined, route: '/admin/campaigns'),
      ],
    ),
    NavCategory(
      title: 'REALTORS & TEAM',
      items: [
        NavItem(label: 'Staff Management & GPS', icon: Icons.badge_outlined, route: '/admin/staff'),
        NavItem(label: 'Partner Network', icon: Icons.handshake_outlined, route: '/admin/partners'),
        NavItem(label: 'ScaleWealth Academy', icon: Icons.school_outlined, route: '/training'),
        NavItem(label: 'Agent Tasks', icon: Icons.task_alt_outlined, route: '/admin/tasks'),
        NavItem(label: 'Daily Reports', icon: Icons.assessment_outlined, route: '/admin/reports'),
      ],
    ),
    NavCategory(
      title: 'FINANCE & CASHFLOW',
      items: [
        NavItem(label: 'Installment Plans', icon: Icons.calendar_view_month_outlined, route: '/admin/installments'),
        NavItem(label: 'Deal Transactions', icon: Icons.receipt_long_outlined, route: '/admin/transactions'),
        NavItem(label: 'Commissions & Splits', icon: Icons.currency_exchange_outlined, route: '/admin/commissions'),
        NavItem(label: 'Withdrawals', icon: Icons.account_balance_wallet_outlined, route: '/admin/withdrawals'),
        NavItem(label: 'Sales Goals & KPIs', icon: Icons.flag_outlined, route: '/admin/goals'),
        NavItem(label: 'Analytics & ROI', icon: Icons.analytics_outlined, route: '/admin/analytics'),
        NavItem(label: 'Settings', icon: Icons.settings_outlined, route: '/admin/settings'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 768;
    final currentRoute = GoRouterState.of(context).uri.toString();

    final drawerContent = _buildSidebarContent(context, ref, currentRoute);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            SizedBox(
              width: 260,
              child: drawerContent,
            ),
            const VerticalDivider(width: 1, color: AppColors.border),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          'ScaleWealth Estate',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.textPrimary, fontSize: 16),
        ),
      ),
      drawer: Drawer(
        child: drawerContent,
      ),
      body: body,
    );
  }

  Widget _buildSidebarContent(BuildContext context, WidgetRef ref, String currentRoute) {
    final companyState = ref.watch(companyProvider);
    final authState = ref.watch(authProvider);

    final company = companyState.company;
    final profile = authState.profile;

    return Container(
      color: AppColors.surface,
      child: Column(
        children: [
          // Company Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                    image: company?.logoUrl != null
                        ? DecorationImage(image: NetworkImage(company!.logoUrl!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: company?.logoUrl == null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company?.name ?? 'ScaleWealth Estate',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Agency Portal',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Nav Items List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              itemCount: _categories.length,
              itemBuilder: (context, catIndex) {
                final category = _categories[catIndex];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                      child: Text(
                        category.title,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textTertiary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    ...category.items.map((item) {
                      final isActive = currentRoute == item.route || currentRoute.startsWith('${item.route}/');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            tileColor: isActive ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent,
                            leading: Icon(
                              item.icon,
                              size: 20,
                              color: isActive ? AppColors.accent : AppColors.textSecondary,
                            ),
                            title: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                                color: isActive ? AppColors.accent : AppColors.textPrimary,
                              ),
                            ),
                            onTap: () {
                              if (Scaffold.of(context).isDrawerOpen) {
                                Navigator.pop(context);
                              }
                              context.go(item.route);
                            },
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),

          // Super Admin Platform Switcher (If platform admin)
          if (profile?.role == UserRole.platformAdmin)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  tileColor: AppColors.primary.withValues(alpha: 0.1),
                  leading: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary, size: 20),
                  title: const Text(
                    'Super Admin Platform',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                  ),
                  onTap: () {
                    if (Scaffold.of(context).isDrawerOpen) {
                      Navigator.pop(context);
                    }
                    context.go('/platform/dashboard');
                  },
                ),
              ),
            ),

          // User Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border.withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.border,
                  backgroundImage: profile?.avatarUrl != null ? NetworkImage(profile!.avatarUrl!) : null,
                  child: profile?.avatarUrl == null ? const Icon(Icons.person, size: 18, color: AppColors.textTertiary) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.fullName ?? 'User Profile',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        profile?.role.label ?? 'Admin',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.logout, size: 18, color: AppColors.textTertiary),
                  tooltip: 'Logout',
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
