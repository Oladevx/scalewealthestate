import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

class Breadcrumbs extends StatelessWidget {
  const Breadcrumbs({super.key});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final segments = location.split('/').where((s) => s.isNotEmpty).toList();

    if (segments.isEmpty) return const SizedBox.shrink();

    final breadcrumbs = <Map<String, String>>[];
    String accumulatedPath = '';

    for (final segment in segments) {
      accumulatedPath += '/$segment';
      String label = _formatSegmentLabel(segment);
      breadcrumbs.add({'label': label, 'path': accumulatedPath});
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            InkWell(
              onTap: () => context.go('/admin/dashboard'),
              child: const Icon(Icons.home_outlined, size: 16, color: AppColors.textTertiary),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.chevron_right, size: 14, color: AppColors.textTertiary),
            ),
            ...breadcrumbs.asMap().entries.map((entry) {
              final isLast = entry.key == breadcrumbs.length - 1;
              final item = entry.value;

              return Row(
                children: [
                  if (entry.key > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.chevron_right, size: 14, color: AppColors.textTertiary),
                    ),
                  InkWell(
                    onTap: isLast ? null : () => context.go(item['path']!),
                    child: Text(
                      item['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isLast ? FontWeight.bold : FontWeight.w500,
                        color: isLast ? AppColors.accent : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  String _formatSegmentLabel(String segment) {
    switch (segment) {
      case 'admin':
        return 'Admin';
      case 'dashboard':
        return 'Dashboard';
      case 'leads':
        return 'Leads';
      case 'properties':
        return 'Properties';
      case 'inspections':
        return 'Inspections';
      case 'partners':
        return 'Partners';
      case 'invite-staff':
        return 'Invite Staff';
      case 'commissions':
        return 'Commissions';
      case 'withdrawals':
        return 'Withdrawals';
      case 'campaigns':
        return 'Campaigns';
      case 'generator':
        return 'Generator';
      case 'performance':
        return 'Landing Pages';
      case 'messaging':
        return 'Messaging';
      case 'bulk':
        return 'Bulk Send';
      case 'analytics':
        return 'Analytics';
      case 'reports':
        return 'Reports';
      case 'academy':
        return 'Academy';
      case 'company-profile':
        return 'Branding';
      case 'subscriptions':
        return 'Subscriptions';
      case 'settings':
        return 'Settings';
      case 'add':
        return 'New';
      case 'import':
        return 'Import';
      case 'export':
        return 'Export';
      default:
        if (segment.length > 8 && RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(segment)) {
          return '${segment.substring(0, 6)}...';
        }
        return segment.replaceAll('_', ' ').replaceAll('-', ' ');
    }
  }
}
