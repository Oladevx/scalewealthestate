import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// Platform Release Notes & Changelog screen.
class ChangelogScreen extends StatelessWidget {
  const ChangelogScreen({super.key});

  final List<Map<String, dynamic>> _releases = const [
    {
      'version': 'v2.4.0 (July 2026)',
      'date': 'July 24, 2026',
      'changes': [
        'Paystack Automated Subscription Tiers (Starter ₦25k, Growth ₦75k, Enterprise ₦200k).',
        'Staff Scale Academy with interactive modules & 80% passing threshold exams.',
        'Bulk SMS (Termii API) and Bulk Email (Resend API) messaging broadcast tools.',
        'Plan lead limit capacity guards (Free 50, Starter 2,000, Growth 5,000, Enterprise Unlimited).',
        'Dynamic SEO metadata management for social link sharing.',
      ],
    },
    {
      'version': 'v2.1.0 (June 2026)',
      'date': 'June 15, 2026',
      'changes': [
        'Multi-tenant agency portal architecture.',
        'Affiliate partner commission tracking and withdrawal requests.',
        'Instant Demo 1-tap role access for Admin, Manager, Marketer, Partner, and Buyer.',
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Release Notes & Changelog', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(24),
        itemCount: _releases.length,
        itemBuilder: (context, index) {
          final rel = _releases[index];
          final changes = rel['changes'] as List<String>;
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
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
                      Text(rel['version'] as String, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(rel['date'] as String, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                  const Divider(height: 24),
                  ...changes.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent)),
                            Expanded(child: Text(c, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.4))),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
