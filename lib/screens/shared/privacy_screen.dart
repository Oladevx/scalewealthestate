import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// Privacy Policy legal compliance page.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Privacy Policy', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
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
            Text('Privacy & Data Protection Policy', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Last updated: July 2026', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 24),
            _buildSection(
              '1. Data Collection',
              'We collect information required to operate your real estate portal, including user name, phone number, email address, property listings, and buyer inquiry logs.',
            ),
            _buildSection(
              '2. Data Security & Storage',
              'Your data is secured using SSL/TLS encryption and encrypted database instances hosted on Supabase Cloud. Paystack handles payment security under PCI-DSS Level 1 compliance.',
            ),
            _buildSection(
              '3. Self-Service Account Deletion',
              'You have the right to request full erasure of your account and agency data at any time by contacting support or submitting a data purge request.',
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
