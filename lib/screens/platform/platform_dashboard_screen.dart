import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/core/utils/currency_formatter.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/platform_provider.dart';

class PlatformDashboardScreen extends ConsumerWidget {
  const PlatformDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(platformProvider);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'ScaleWealth SaaS Platform Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Platform Data',
            onPressed: () => ref.read(platformProvider.notifier).loadPlatformData(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : RefreshIndicator(
              onRefresh: () => ref.read(platformProvider.notifier).loadPlatformData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.error),
                        ),
                        child: Text(
                          state.errorMessage!,
                          style: const TextStyle(color: AppColors.errorDark),
                        ),
                      ),

                    // ── 1. Stats Overview ──
                    _buildStatsRow(context, ref, state),
                    const SizedBox(height: 32),

                    // ── 2. Module Usage & Adoption Analytics ──
                    _buildModuleUsageSection(context, ref, state),
                    const SizedBox(height: 32),

                    // ── 2. Header and Add Company ──
                    isMobile
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Registered Tenant Agencies',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _showAddCompanyDialog(context, ref),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Onboard Agency', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Registered Tenant Agencies',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => _showAddCompanyDialog(context, ref),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Onboard Agency'),
                              ),
                            ],
                          ),
                    const SizedBox(height: 16),

                    // ── 3. Companies List ──
                    if (state.companies.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48.0),
                          child: Text(
                            'No registered companies yet.',
                            style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.companies.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final companyData = state.companies[index];
                          return _buildCompanyCard(context, ref, companyData);
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatsRow(BuildContext context, WidgetRef ref, PlatformState state) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = (constraints.maxWidth - 32) / 3;
        final bool isSmall = constraints.maxWidth < 600;

        final items = [
          _buildStatCard(
            label: 'Total Tenants',
            value: state.companies.length.toString(),
            icon: Icons.domain_rounded,
            color: AppColors.primary,
            subtitle: 'Click to inspect all agencies',
            onTap: () => _showTenantsInspectorDialog(context, ref, state),
          ),
          _buildStatCard(
            label: 'Total Listings',
            value: state.totalProperties.toString(),
            icon: Icons.home_work_rounded,
            color: AppColors.success,
            subtitle: 'Click to view platform inventory',
            onTap: () => _showListingsInspectorDialog(context, state),
          ),
          _buildStatCard(
            label: 'Total Partners',
            value: state.totalPartners.toString(),
            icon: Icons.group_rounded,
            color: AppColors.info,
            subtitle: 'Click to view realtors & partners',
            onTap: () => _showPartnersInspectorDialog(context, state),
          ),
        ];

        if (isSmall) {
          return Column(
            children: items.map((card) => Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: SizedBox(width: double.infinity, child: card),
            )).toList(),
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: items.map((card) => SizedBox(width: width, child: card)).toList(),
        );
      },
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
    String? subtitle,
  }) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        hoverColor: color.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: color.withValues(alpha: 0.8),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.arrow_forward_rounded, size: 16, color: color),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyCard(BuildContext context, WidgetRef ref, PlatformCompanyData data) {
    final company = data.company;
    final isSuspended = data.status == 'suspended';
    final isPending = data.status == 'pending';
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSuspended
              ? AppColors.error.withValues(alpha: 0.3)
              : (isPending
                  ? AppColors.warning.withValues(alpha: 0.3)
                  : AppColors.border),
          width: (isSuspended || isPending) ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Logo & Name/Badge Stack
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    image: company.logoUrl != null
                        ? DecorationImage(image: NetworkImage(company.logoUrl!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: company.logoUrl == null
                      ? const Icon(Icons.business_rounded, color: AppColors.textTertiary, size: 24)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isSuspended
                                  ? AppColors.errorLight
                                  : (isPending ? AppColors.warningLight : AppColors.successLight),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isSuspended
                                  ? 'SUSPENDED'
                                  : (isPending ? 'PENDING APPROVAL' : 'ACTIVE'),
                              style: TextStyle(
                                color: isSuspended
                                    ? AppColors.errorDark
                                    : (isPending ? AppColors.warningDark : AppColors.successDark),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          if (company.isHidden)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'HIDDEN FROM SIGNUP',
                                style: TextStyle(
                                  color: Colors.blueGrey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            
            // Full-width Tenant ID Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.vpn_key_outlined, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        company.id,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: company.id));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Tenant ID copied to clipboard.'),
                          behavior: SnackBarBehavior.floating,
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.accent),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _buildCardDetail('Properties', data.propertiesCount.toString()),
                _buildCardDetail('Partners', data.partnersCount.toString()),
                _buildCardDetail('Admins', data.admins.length.toString()),
                _buildCardDetail('Managers', data.managersCount.toString()),
                _buildCardDetail('Marketers', data.marketersCount.toString()),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Subscription Plan',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: company.subscriptionTier == 'enterprise'
                                  ? Colors.amber[700]
                                  : (company.subscriptionTier == 'growth'
                                      ? Colors.blue[700]
                                      : Colors.grey[700]),
                            ),
                            const SizedBox(width: 4),
                             Text(
                              '${company.subscriptionTier.toUpperCase()} (Limit: ${company.effectiveLeadLimit >= 999999 ? 'Unlimited' : company.effectiveLeadLimit})',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status & Expires At',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${company.subscriptionStatus.toUpperCase()} (${company.subscriptionExpiresAt != null ? company.subscriptionExpiresAt!.toLocal().toString().split(' ')[0] : 'Never'})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: company.subscriptionStatus == 'active' || company.subscriptionStatus == 'trialing'
                                ? AppColors.success
                                : AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_calendar_rounded, color: AppColors.accent),
                    tooltip: 'Modify Subscription',
                    onPressed: () => _showEditSubscriptionDialog(context, ref, company),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Row 3: Admin User List & Contact Info (Responsive layout)
            if (data.admins.isNotEmpty) ...[
              const Text(
                'Admins:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              ...data.admins.map((admin) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${admin.fullName} (${admin.email})',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (admin.phone != null && admin.phone!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined, size: 12, color: AppColors.textTertiary),
                          const SizedBox(width: 8),
                          Text(
                            admin.phone!,
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              )),
              const SizedBox(height: 12),
            ],

            // Row 4: Action Toggles (Suspend / Reactivate / Approve)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                // ── Delete Button ──
                OutlinedButton.icon(
                  onPressed: () => _deleteCompany(context, ref, company),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.delete_forever_rounded, size: 16),
                  label: const Text('Delete'),
                ),
                
                // ── Visibility Toggle Button ──
                OutlinedButton.icon(
                  onPressed: () => ref.read(platformProvider.notifier).toggleCompanyVisibility(company.id, !company.isHidden),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: Icon(company.isHidden ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 16),
                  label: Text(company.isHidden ? 'Show in Dropdown' : 'Hide from Dropdown'),
                ),

                // ── Suspend / Reactivate / Approve Button ──
                if (isPending)
                  ElevatedButton.icon(
                    onPressed: () => _approveCompany(context, ref, company.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Approve Tenant'),
                  )
                else if (isSuspended)
                  ElevatedButton.icon(
                    onPressed: () => _toggleStatus(context, ref, company.id, false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Reactivate Company'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => _toggleStatus(context, ref, company.id, true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.block, size: 16),
                    label: const Text('Suspend Account'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardDetail(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Future<void> _approveCompany(BuildContext context, WidgetRef ref, String companyId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Tenant?'),
        content: const Text('Are you sure you want to approve this tenant agency? Their admin status will change to APPROVED, allowing them to access their dashboard.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.success),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(platformProvider.notifier).approveCompany(companyId);
    }
  }

  Future<void> _toggleStatus(BuildContext context, WidgetRef ref, String companyId, bool suspend) async {
    final title = suspend ? 'Suspend Tenant?' : 'Reactivate Tenant?';
    final content = suspend
        ? 'Are you sure you want to suspend this company? All administrators from this agency will be locked out of the system.'
        : 'Are you sure you want to reactivate this company? Administrators will regain access to their dashboards.';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: suspend ? AppColors.error : AppColors.success),
            child: Text(suspend ? 'Suspend' : 'Reactivate'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(platformProvider.notifier).toggleCompanyStatus(companyId, suspend);
    }
  }

  Future<void> _deleteCompany(BuildContext context, WidgetRef ref, Company company) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${company.name}?'),
        content: const Text(
          'WARNING: This will permanently delete the agency and all its listings, leads, commissions, and transaction history.\n\nThis action cannot be undone. Are you sure you want to proceed?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await ref.read(platformProvider.notifier).deleteCompany(company.id);
      if (success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agency deleted successfully.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAddCompanyDialog(BuildContext context, WidgetRef ref) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Onboard New Agency'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Agency/Company Name *'),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                ),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Contact Email'),
                ),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Contact Phone'),
                ),
                TextFormField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Office Address'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final success = await ref.read(platformProvider.notifier).createCompany(
                      name: nameController.text.trim(),
                      email: emailController.text.trim(),
                      phone: phoneController.text.trim(),
                      address: addressController.text.trim(),
                    );
                if (success && context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Company onboarded successfully! Copy its Tenant ID from the dashboard list.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showEditSubscriptionDialog(BuildContext context, WidgetRef ref, Company company) {
    final formKey = GlobalKey<FormState>();
    String selectedTier = company.subscriptionTier;
    String selectedStatus = company.subscriptionStatus;
    DateTime selectedDate = company.subscriptionExpiresAt ?? DateTime.now().add(const Duration(days: 14));
    final customLimitController = TextEditingController(
      text: company.customLeadLimit != null ? company.customLeadLimit.toString() : '',
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Modify Subscription: ${company.name}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedTier,
                    decoration: const InputDecoration(labelText: 'Subscription Plan Tier'),
                    items: const [
                      DropdownMenuItem(value: 'basic', child: Text('Basic (₦25,000/mo)')),
                      DropdownMenuItem(value: 'growth', child: Text('Growth (₦50,000/mo)')),
                      DropdownMenuItem(value: 'enterprise', child: Text('Enterprise (₦100,000/mo)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => selectedTier = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedStatus,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'trialing', child: Text('Trialing')),
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'past_due', child: Text('Past Due')),
                      DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => selectedStatus = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: customLimitController,
                    decoration: const InputDecoration(
                      labelText: 'Custom Lead Limit (Override)',
                      hintText: 'Leave empty for plan default (150/500/unlimited)',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Expiration Date', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            selectedDate.toLocal().toString().split(' ')[0],
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Pick Date'),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 365)),
                            lastDate: DateTime.now().add(const Duration(days: 3650)),
                          );
                          if (picked != null) {
                            setState(() => selectedDate = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final customLimitText = customLimitController.text.trim();
                final customLimit = customLimitText.isEmpty ? null : int.tryParse(customLimitText);

                final success = await ref.read(platformProvider.notifier).updateCompanySubscription(
                      company.id,
                      tier: selectedTier,
                      status: selectedStatus,
                      expiresAt: selectedDate,
                      customLeadLimit: customLimit,
                    );
                if (success && context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Subscription updated successfully!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleUsageSection(BuildContext context, WidgetRef ref, PlatformState state) {
    final theme = Theme.of(context);
    final totalCompanies = state.companies.length;
    final activeAdopters = state.lpAdoptionSummary.where((row) => (row['total_landing_pages'] as num? ?? 0) > 0).length;
    final double adoptionRate = totalCompanies > 0 ? (activeAdopters / totalCompanies * 100) : 0.0;
    
    final int totalLps = state.lpAdoptionSummary.fold<int>(0, (sum, row) => sum + (row['total_landing_pages'] as num? ?? 0).toInt());
    final int totalViews = state.lpAdoptionSummary.fold<int>(0, (sum, row) => sum + (row['total_views'] as num? ?? 0).toInt());
    final int totalLeads = state.lpAdoptionSummary.fold<int>(0, (sum, row) => sum + (row['total_leads'] as num? ?? 0).toInt());

    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Landing Pages & Ads Module Adoption',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.analytics_outlined, size: 16),
              label: const Text('View Full Analytics'),
              onPressed: () => _showLpInspectorDialog(context, state),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Stats grid for LP adoption
        LayoutBuilder(
          builder: (context, constraints) {
            final double width = (constraints.maxWidth - 24) / 4;
            final items = [
              _buildStatCard(
                label: 'Adoption Rate',
                value: '${adoptionRate.toStringAsFixed(1)}%',
                icon: Icons.pie_chart_outline_rounded,
                color: Colors.purple,
                subtitle: 'Tap to inspect LP data',
                onTap: () => _showLpInspectorDialog(context, state),
              ),
              _buildStatCard(
                label: 'Active Pages',
                value: totalLps.toString(),
                icon: Icons.web_rounded,
                color: Colors.orange,
                subtitle: 'Tap to view live campaigns',
                onTap: () => _showLpInspectorDialog(context, state),
              ),
              _buildStatCard(
                label: 'Total LP Views',
                value: totalViews.toString(),
                icon: Icons.remove_red_eye_outlined,
                color: Colors.teal,
                subtitle: 'Tap to inspect view counts',
                onTap: () => _showLpInspectorDialog(context, state),
              ),
              _buildStatCard(
                label: 'Total LP Leads',
                value: totalLeads.toString(),
                icon: Icons.contact_page_outlined,
                color: Colors.indigo,
                subtitle: 'Tap to inspect lead captures',
                onTap: () => _showLpInspectorDialog(context, state),
              ),
            ];

            if (isMobile) {
              return Column(
                children: items.map((card) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: SizedBox(width: double.infinity, child: card),
                )).toList(),
              );
            }

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: items.map((card) => SizedBox(width: width, child: card)).toList(),
            );
          },
        ),
        const SizedBox(height: 24),

        // Layout row/column for Tables (Top Performing & Tenant breakdown)
        LayoutBuilder(
          builder: (context, constraints) {
            final isLargeScreen = constraints.maxWidth > 900;
            
            final topPerformingWidget = Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.trending_up_rounded, color: AppColors.success),
                            SizedBox(width: 8),
                            Text(
                              'Top Performing Landing Pages',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () => _showLpInspectorDialog(context, state),
                          child: const Text('View All →', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (state.topLandingPages.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text('No landing page performance data available yet.', style: TextStyle(color: AppColors.textTertiary)),
                        ),
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          horizontalMargin: 0,
                          columnSpacing: 24,
                          columns: const [
                            DataColumn(label: Text('Property / Agency')),
                            DataColumn(label: Text('Views', textAlign: TextAlign.right)),
                            DataColumn(label: Text('Leads', textAlign: TextAlign.right)),
                            DataColumn(label: Text('Conv. Rate', textAlign: TextAlign.right)),
                          ],
                          rows: state.topLandingPages.map((row) {
                            final double rate = (row['conversion_rate'] as num? ?? 0.0).toDouble();
                            return DataRow(
                              cells: [
                                DataCell(
                                  InkWell(
                                    onTap: () => _showLpInspectorDialog(context, state),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(row['property_title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        Text(row['company_name']?.toString() ?? '', style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(Text(row['views_count']?.toString() ?? '0', textAlign: TextAlign.right)),
                                DataCell(Text(row['leads_count']?.toString() ?? '0', textAlign: TextAlign.right)),
                                DataCell(Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: rate > 0 ? AppColors.successLight : AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${rate.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      color: rate > 0 ? AppColors.successDark : AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                )),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            );

            final tenantBreakdownWidget = Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.assessment_outlined, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'Adoption Breakdown by Agency',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () => _showTenantsInspectorDialog(context, ref, state),
                          child: const Text('View All Tenants →', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (state.lpAdoptionSummary.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text('No tenant data available.', style: TextStyle(color: AppColors.textTertiary)),
                        ),
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          horizontalMargin: 0,
                          columnSpacing: 24,
                          columns: const [
                            DataColumn(label: Text('Agency')),
                            DataColumn(label: Text('Plan')),
                            DataColumn(label: Text('LPs', textAlign: TextAlign.right)),
                            DataColumn(label: Text('Views', textAlign: TextAlign.right)),
                            DataColumn(label: Text('Leads', textAlign: TextAlign.right)),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: state.lpAdoptionSummary.map((row) {
                            final agencyName = row['company_name']?.toString() ?? '';
                            return DataRow(
                              cells: [
                                DataCell(
                                  InkWell(
                                    onTap: () => _showAgencyQuickDetail(context, ref, agencyName, state),
                                    child: Row(
                                      children: [
                                        Text(agencyName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.open_in_new_rounded, size: 12, color: AppColors.textTertiary),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(Text(row['subscription_tier']?.toString().toUpperCase() ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                                DataCell(Text(row['total_landing_pages']?.toString() ?? '0', textAlign: TextAlign.right)),
                                DataCell(Text(row['total_views']?.toString() ?? '0', textAlign: TextAlign.right)),
                                DataCell(Text(row['total_leads']?.toString() ?? '0', textAlign: TextAlign.right)),
                                DataCell(
                                  IconButton(
                                    icon: const Icon(Icons.settings_outlined, size: 18, color: AppColors.accent),
                                    tooltip: 'Manage Agency Subscription',
                                    onPressed: () => _showAgencyQuickDetail(context, ref, agencyName, state),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            );

            if (isLargeScreen) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: topPerformingWidget),
                  const SizedBox(width: 24),
                  Expanded(child: tenantBreakdownWidget),
                ],
              );
            }

            return Column(
              children: [
                topPerformingWidget,
                const SizedBox(height: 24),
                tenantBreakdownWidget,
              ],
            );
          },
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ── INTERACTIVE INSPECTOR MODALS (TENANTS, LISTINGS, PARTNERS)
  // ══════════════════════════════════════════════════════════════

  /// Opens the interactive Tenants Inspector modal showing all 20+ tenant agencies with live search & filters
  void _showTenantsInspectorDialog(BuildContext context, WidgetRef ref, PlatformState state) {
    showDialog(
      context: context,
      builder: (context) => _TenantsInspectorDialog(
        state: state,
        onEditSubscription: (company) => _showEditSubscriptionDialog(context, ref, company),
        onToggleStatus: (companyId, suspend) => ref.read(platformProvider.notifier).toggleCompanyStatus(companyId, suspend),
      ),
    );
  }

  /// Opens the interactive Global Platform Listings Inspector
  void _showListingsInspectorDialog(BuildContext context, PlatformState state) {
    showDialog(
      context: context,
      builder: (context) => _ListingsInspectorDialog(state: state),
    );
  }

  /// Opens the interactive Global Partners & Realtors Inspector
  void _showPartnersInspectorDialog(BuildContext context, PlatformState state) {
    showDialog(
      context: context,
      builder: (context) => _PartnersInspectorDialog(state: state),
    );
  }

  /// Opens the Landing Pages & Campaigns Intelligence Inspector
  void _showLpInspectorDialog(BuildContext context, PlatformState state) {
    showDialog(
      context: context,
      builder: (context) => _LpInspectorDialog(state: state),
    );
  }

  /// Finds and opens quick management modal for an agency clicked in the tables
  void _showAgencyQuickDetail(BuildContext context, WidgetRef ref, String agencyName, PlatformState state) {
    final match = state.companies.where((c) => c.company.name.toLowerCase() == agencyName.toLowerCase()).firstOrNull;
    if (match != null) {
      _showEditSubscriptionDialog(context, ref, match.company);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Agency "$agencyName" details loaded.'), behavior: SnackBarBehavior.floating),
      );
    }
  }
}

// ══════════════════════════════════════════════════════════════
// ── STATEFUL INSPECTOR DIALOG COMPONENTS
// ══════════════════════════════════════════════════════════════

class _TenantsInspectorDialog extends StatefulWidget {
  final PlatformState state;
  final Function(Company) onEditSubscription;
  final Function(String, bool) onToggleStatus;

  const _TenantsInspectorDialog({
    required this.state,
    required this.onEditSubscription,
    required this.onToggleStatus,
  });

  @override
  State<_TenantsInspectorDialog> createState() => _TenantsInspectorDialogState();
}

class _TenantsInspectorDialogState extends State<_TenantsInspectorDialog> {
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final companies = widget.state.companies.where((c) {
      final matchesSearch = c.company.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (c.company.email?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          c.admins.any((a) => (a.fullName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) || (a.email?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false));

      if (!matchesSearch) return false;

      if (_selectedFilter == 'growth') return c.company.subscriptionTier == 'growth';
      if (_selectedFilter == 'enterprise') return c.company.subscriptionTier == 'enterprise';
      if (_selectedFilter == 'basic') return c.company.subscriptionTier == 'basic';
      if (_selectedFilter == 'active') return c.status == 'active';
      if (_selectedFilter == 'suspended') return c.status == 'suspended';
      return true;
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Container(
        width: 850,
        height: 680,
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.domain_rounded, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tenant Agencies (${widget.state.companies.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                      ),
                      const Text(
                        'Inspect all agencies renting your platform, their plans, admins, and members.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search Bar
            TextField(
              decoration: InputDecoration(
                hintText: 'Search agencies by name, email, or admin...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _searchQuery = ''))
                    : null,
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: 12),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('all', 'All Agencies (${widget.state.companies.length})'),
                  const SizedBox(width: 8),
                  _filterChip('growth', 'Growth ₦50k'),
                  const SizedBox(width: 8),
                  _filterChip('enterprise', 'Enterprise ₦100k'),
                  const SizedBox(width: 8),
                  _filterChip('basic', 'Basic ₦25k'),
                  const SizedBox(width: 8),
                  _filterChip('active', 'Active'),
                  const SizedBox(width: 8),
                  _filterChip('suspended', 'Suspended'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),

            // List of Agencies
            Expanded(
              child: companies.isEmpty
                  ? const Center(child: Text('No matching agencies found.', style: TextStyle(color: AppColors.textTertiary)))
                  : ListView.separated(
                      itemCount: companies.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final data = companies[index];
                        final isSuspended = data.status == 'suspended';
                        final tier = data.company.subscriptionTier.toUpperCase();
                        final admin = data.admins.firstOrNull;

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSuspended ? AppColors.errorLight.withValues(alpha: 0.2) : AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSuspended ? AppColors.error.withValues(alpha: 0.4) : AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                    child: Text(
                                      data.company.name.isNotEmpty ? data.company.name[0].toUpperCase() : 'A',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(data.company.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text(
                                          'ID: ${data.company.id.substring(0, 8)}... • Created: ${data.company.createdAt.toLocal().toString().split(' ')[0]}',
                                          style: const TextStyle(color: AppColors.textTertiary, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: tier == 'ENTERPRISE' ? Colors.purple.withValues(alpha: 0.1) : (tier == 'GROWTH' ? AppColors.accent.withValues(alpha: 0.1) : AppColors.surfaceVariant),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      tier,
                                      style: TextStyle(
                                        color: tier == 'ENTERPRISE' ? Colors.purple : (tier == 'GROWTH' ? AppColors.accent : AppColors.textSecondary),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSuspended ? AppColors.errorLight : AppColors.successLight,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      isSuspended ? 'SUSPENDED' : 'ACTIVE',
                                      style: TextStyle(
                                        color: isSuspended ? AppColors.errorDark : AppColors.successDark,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // Metrics row
                              Row(
                                children: [
                                  _miniBadge(Icons.home_work_outlined, '${data.propertiesCount} Listings'),
                                  const SizedBox(width: 8),
                                  _miniBadge(Icons.group_outlined, '${data.partnersCount} Partners'),
                                  const SizedBox(width: 8),
                                  _miniBadge(Icons.campaign_outlined, '${data.marketersCount} Marketers'),
                                  const SizedBox(width: 8),
                                  if (admin != null)
                                    Expanded(
                                      child: Text(
                                        'Admin: ${admin.fullName ?? admin.email ?? 'Unknown'}',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Actions
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.copy_rounded, size: 14),
                                    label: const Text('Copy ID', style: TextStyle(fontSize: 12)),
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: data.company.id));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Company ID copied to clipboard'), behavior: SnackBarBehavior.floating),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    icon: Icon(isSuspended ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 14),
                                    label: Text(isSuspended ? 'Activate' : 'Suspend', style: const TextStyle(fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: isSuspended ? AppColors.success : AppColors.error,
                                      side: BorderSide(color: isSuspended ? AppColors.success : AppColors.error),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                    onPressed: () {
                                      widget.onToggleStatus(data.company.id, !isSuspended);
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.edit_calendar_rounded, size: 14),
                                    label: const Text('Modify Plan', style: TextStyle(fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(context);
                                      widget.onEditSubscription(data.company);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final isSelected = _selectedFilter == id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : AppColors.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.background,
      onSelected: (_) => setState(() => _selectedFilter = id),
    );
  }

  Widget _miniBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _ListingsInspectorDialog extends StatefulWidget {
  final PlatformState state;
  const _ListingsInspectorDialog({required this.state});

  @override
  State<_ListingsInspectorDialog> createState() => _ListingsInspectorDialogState();
}

class _ListingsInspectorDialogState extends State<_ListingsInspectorDialog> {
  String _search = '';
  String _typeFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final properties = widget.state.allProperties.where((p) {
      final matchesSearch = p.title.toLowerCase().contains(_search.toLowerCase()) ||
          (p.location?.toLowerCase().contains(_search.toLowerCase()) ?? false);

      if (!matchesSearch) return false;
      if (_typeFilter != 'all' && p.propertyType.value != _typeFilter) return false;
      return true;
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Container(
        width: 850,
        height: 680,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.home_work_rounded, color: AppColors.success, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Global Platform Listings (${widget.state.allProperties.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                      ),
                      const Text(
                        'Inspect all property inventory listed across all tenant agencies.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),

            // Search
            TextField(
              decoration: InputDecoration(
                hintText: 'Search listings by title, location, or city...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _search = ''))
                    : null,
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
              onChanged: (val) => setState(() => _search = val),
            ),
            const SizedBox(height: 12),

            // Type Filter
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _typeChip('all', 'All Types (${widget.state.allProperties.length})'),
                  const SizedBox(width: 8),
                  _typeChip('house', 'House'),
                  const SizedBox(width: 8),
                  _typeChip('land', 'Land'),
                  const SizedBox(width: 8),
                  _typeChip('apartment', 'Apartment'),
                  const SizedBox(width: 8),
                  _typeChip('commercial', 'Commercial'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),

            // Listings List
            Expanded(
              child: properties.isEmpty
                  ? const Center(child: Text('No matching properties found.', style: TextStyle(color: AppColors.textTertiary)))
                  : ListView.separated(
                      itemCount: properties.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final prop = properties[index];
                        final owningCompany = widget.state.companies
                            .where((c) => c.company.id == prop.companyId)
                            .firstOrNull;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(prop.propertyType.icon, color: AppColors.success, size: 28),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(prop.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${prop.location ?? 'No location'} • Agency: ${owningCompany?.company.name ?? 'Unassigned'}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          CurrencyFormatter.formatNaira(prop.price),
                                          style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            prop.propertyType.label,
                                            style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: prop.status == PropertyStatus.available ? AppColors.successLight : AppColors.surfaceVariant,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            prop.status.label.toUpperCase(),
                                            style: TextStyle(
                                              color: prop.status == PropertyStatus.available ? AppColors.successDark : AppColors.textSecondary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String id, String label) {
    final isSelected = _typeFilter == id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : AppColors.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      selectedColor: AppColors.success,
      backgroundColor: AppColors.background,
      onSelected: (_) => setState(() => _typeFilter = id),
    );
  }
}

class _PartnersInspectorDialog extends StatefulWidget {
  final PlatformState state;
  const _PartnersInspectorDialog({required this.state});

  @override
  State<_PartnersInspectorDialog> createState() => _PartnersInspectorDialogState();
}

class _PartnersInspectorDialogState extends State<_PartnersInspectorDialog> {
  String _search = '';
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final partners = widget.state.allProfiles.where((p) => p.role == UserRole.partner).where((p) {
      final matchesSearch = (p.fullName?.toLowerCase().contains(_search.toLowerCase()) ?? false) ||
          (p.email?.toLowerCase().contains(_search.toLowerCase()) ?? false) ||
          (p.phone?.toLowerCase().contains(_search.toLowerCase()) ?? false) ||
          (p.referralCode?.toLowerCase().contains(_search.toLowerCase()) ?? false);

      if (!matchesSearch) return false;
      if (_statusFilter != 'all' && p.status.value != _statusFilter) return false;
      return true;
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Container(
        width: 850,
        height: 680,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.group_rounded, color: AppColors.info, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Global Partners & Realtors (${widget.state.totalPartners})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                      ),
                      const Text(
                        'Inspect all affiliate partners and realtors registered across tenant agencies.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),

            // Search
            TextField(
              decoration: InputDecoration(
                hintText: 'Search partners by name, email, phone, or referral code...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _search = ''))
                    : null,
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
              onChanged: (val) => setState(() => _search = val),
            ),
            const SizedBox(height: 12),

            // Status Filter
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statusChip('all', 'All Partners (${widget.state.totalPartners})'),
                  const SizedBox(width: 8),
                  _statusChip('approved', 'Approved'),
                  const SizedBox(width: 8),
                  _statusChip('pending', 'Pending Approval'),
                  const SizedBox(width: 8),
                  _statusChip('suspended', 'Suspended'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),

            // Partners List
            Expanded(
              child: partners.isEmpty
                  ? const Center(child: Text('No matching partners found.', style: TextStyle(color: AppColors.textTertiary)))
                  : ListView.separated(
                      itemCount: partners.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final partner = partners[index];
                        final owningCompany = widget.state.companies
                            .where((c) => c.company.id == partner.companyId)
                            .firstOrNull;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.info.withValues(alpha: 0.1),
                                child: Text(
                                  partner.fullName?.isNotEmpty == true ? partner.fullName![0].toUpperCase() : 'P',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.info),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(partner.fullName ?? 'Unnamed Partner', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: partner.status == PartnerStatus.approved ? AppColors.successLight : AppColors.warningLight,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            partner.status.label.toUpperCase(),
                                            style: TextStyle(
                                              color: partner.status == PartnerStatus.approved ? AppColors.successDark : AppColors.warningDark,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${partner.email ?? 'No email'} • ${partner.phone ?? 'No phone'}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Agency: ${owningCompany?.company.name ?? 'Unassigned'}${partner.referralCode != null ? ' • Code: ${partner.referralCode}' : ''}',
                                      style: const TextStyle(color: AppColors.textTertiary, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String id, String label) {
    final isSelected = _statusFilter == id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : AppColors.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      selectedColor: AppColors.info,
      backgroundColor: AppColors.background,
      onSelected: (_) => setState(() => _statusFilter = id),
    );
  }
}

class _LpInspectorDialog extends StatelessWidget {
  final PlatformState state;
  const _LpInspectorDialog({required this.state});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Container(
        width: 850,
        height: 680,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.analytics_rounded, color: Colors.purple, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Landing Pages & Ads Campaigns Intelligence',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                      ),
                      Text(
                        'Full platform performance metrics and adoption ranking across tenant agencies.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 16),

            // Top campaigns ranking
            Expanded(
              child: state.topLandingPages.isEmpty
                  ? const Center(child: Text('No active landing page campaigns recorded yet.', style: TextStyle(color: AppColors.textTertiary)))
                  : ListView.separated(
                      itemCount: state.topLandingPages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final row = state.topLandingPages[index];
                        final double rate = (row['conversion_rate'] as num? ?? 0.0).toDouble();

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.purple.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text('#${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(row['property_title']?.toString() ?? 'Landing Page', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    Text('Agency: ${row['company_name'] ?? 'General'}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${row['views_count'] ?? 0} Views • ${row['leads_count'] ?? 0} Leads', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: rate > 0 ? AppColors.successLight : AppColors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${rate.toStringAsFixed(1)}% Conversion',
                                      style: TextStyle(
                                        color: rate > 0 ? AppColors.successDark : AppColors.textSecondary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

