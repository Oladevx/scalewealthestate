import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// Terms of Service legal compliance page.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Terms of Service', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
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
            Text('ScaleWealth Estate Terms of Service', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Last updated: July 2026', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 24),
            _buildSection(
              '1. Acceptance of Terms',
              'By accessing or using ScaleWealth Estate CRM, you agree to be bound by these Terms of Service. If you do not agree to these terms, please do not use our services.',
            ),
            _buildSection(
              '2. Subscription Plans & Billing',
              'Real estate agencies subscribe to monthly plan tiers (Starter, Growth, Enterprise) processed automatically via Paystack. Subscription renewals occur on a recurring 30-day billing cycle.',
            ),
            _buildSection(
              '3. Lead & Data Privacy',
              'All leads, client contacts, and property documents uploaded to your agency portal remain the exclusive property of your real estate agency.',
            ),
            _buildSection(
              '4. Partner Commissions',
              'Affiliate partner commissions and payouts are calculated based on property commission rates established by the listing agency.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          Text(content, style: const TextStyle(color: AppColors.textSecondary, height: 1.5, fontSize: 14)),
        ],
      ),
    );
  }
}
