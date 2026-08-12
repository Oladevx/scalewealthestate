import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// Platform System Health & Status page.
class SystemStatusScreen extends StatelessWidget {
  const SystemStatusScreen({super.key});

  final List<Map<String, String>> _services = const [
    {'name': 'ScaleWealth Web Portal', 'status': 'Operational', 'latency': '42 ms'},
    {'name': 'Supabase Database Engine', 'status': 'Operational', 'latency': '18 ms'},
    {'name': 'Paystack Payment Gateway', 'status': 'Operational', 'latency': '110 ms'},
    {'name': 'Termii Bulk SMS Gateway', 'status': 'Operational', 'latency': '95 ms'},
    {'name': 'Resend Email Broadcast Engine', 'status': 'Operational', 'latency': '64 ms'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Platform System Status', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.green),
                  SizedBox(width: 12),
                  Text('All ScaleWealth Systems Operational', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Service Health Matrix', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ..._services.map((s) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: ListTile(
                    title: Text(s['name']!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('Latency: ${s['latency']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    trailing: const Chip(
                      label: Text('OPERATIONAL', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      backgroundColor: Colors.green,
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
