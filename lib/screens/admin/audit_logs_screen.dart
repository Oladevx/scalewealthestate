import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// System Audit & Security Activity Logs screen.
class AuditLogsScreen extends StatelessWidget {
  const AuditLogsScreen({super.key});

  final List<Map<String, dynamic>> _logs = const [
    {
      'action': 'Subscription Plan Upgrade',
      'user': 'ScaleWealth Agency Admin',
      'details': 'Upgraded portal subscription to Growth Plan (₦50,000 / month).',
      'timestamp': '2 hours ago',
      'icon': Icons.workspace_premium,
      'color': Colors.green,
    },
    {
      'action': 'Staff Member Invited',
      'user': 'ScaleWealth Agency Admin',
      'details': 'Sent registration invitation link to manager@scalewealth.com.',
      'timestamp': '4 hours ago',
      'icon': Icons.person_add_alt_1,
      'color': Colors.blue,
    },
    {
      'action': 'Lead Stage Updated',
      'user': 'Ochohepo Daniel (Manager)',
      'details': 'Moved Chief Alabi Johnson from Contacted to Inspection Booked.',
      'timestamp': '1 day ago',
      'icon': Icons.edit_note,
      'color': Colors.orange,
    },
    {
      'action': 'Property Listing Created',
      'user': 'ScaleWealth Agency Admin',
      'details': 'Added 4 Bedroom Detached Bungalow in Asokoro Main.',
      'timestamp': '2 days ago',
      'icon': Icons.add_home_work,
      'color': Colors.purple,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('System Audit Logs', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: _logs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _logs[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: (item['color'] as Color).withValues(alpha: 0.1),
                child: Icon(item['icon'] as IconData, color: item['color'] as Color, size: 20),
              ),
              title: Text(item['action'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(item['details'] as String, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text('By: ${item['user']} • ${item['timestamp']}', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
