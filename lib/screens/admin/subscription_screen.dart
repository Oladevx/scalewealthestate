import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/paystack_service.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _isProcessing = false;

  Future<void> _handlePaystackCheckout(String planName, double amount, String planCode) async {
    final profile = ref.read(authProvider).profile;
    final email = profile?.email ?? 'agency@scalewealth.com';

    setState(() => _isProcessing = true);

    try {
      final res = await PaystackService.initializeTransaction(
        email: email,
        amountInNaira: amount,
        planCode: planCode,
        callbackUrl: 'https://scalewealthestate.web.app/#/admin/dashboard',
      );

      if (res['success'] == true && res['authorizationUrl'] != null) {
        final Uri url = Uri.parse(res['authorizationUrl']);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Opening Paystack checkout: ${res['authorizationUrl']}')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['message'] ?? 'Paystack error'), backgroundColor: AppColors.error),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Agency Subscriptions', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Current Plan Banner ──
            Card(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.accent, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium, color: AppColors.accent, size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Current Plan: Growth CRM', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          Text('Renews automatically via Paystack', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Chip(
                      label: const Text('ACTIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                      backgroundColor: Colors.green,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            Text('Choose Your Agency Growth Plan', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Scale your lead pipeline, staff team, and automated daily reports.', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 24),

            // ── Plan Cards ──
            _buildPlanCard(
              title: 'Starter Agency Plan',
              price: '₦25,000',
              period: '/ month',
              amount: 25000,
              planCode: 'PLN_starter_25k',
              features: ['2,000 Leads Max Capacity', 'Up to 5 Staff / Partner Agents', 'Basic Document Generator', 'Standard Support & Billing'],
            ),
            const SizedBox(height: 16),
            _buildPlanCard(
              title: 'Growth Agency Plan',
              price: '₦75,000',
              period: '/ month',
              amount: 75000,
              planCode: 'PLN_growth_75k',
              isFeatured: true,
              features: ['5,000 Leads Max Capacity', 'Up to 25 Staff / Partner Agents', 'Bulk SMS & Bulk Email Tools', 'Staff Academy & Certification Exams', 'Paystack Automated Billing'],
            ),
            const SizedBox(height: 16),
            _buildPlanCard(
              title: 'Enterprise Unlimited Plan',
              price: '₦200,000',
              period: '/ month',
              amount: 200000,
              planCode: 'PLN_enterprise_200k',
              features: ['Unlimited Leads Capacity', 'Unlimited Staff, Agents & Managers', 'Custom White-Label Branding', 'Dedicated Account Infrastructure', '24/7 Priority Support'],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required String period,
    required double amount,
    required String planCode,
    required List<String> features,
    bool isFeatured = false,
  }) {
    final theme = Theme.of(context);

    return Card(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isFeatured ? AppColors.accent : AppColors.border, width: isFeatured ? 2 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                if (isFeatured)
                  Chip(
                    label: const Text('RECOMMENDED', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    backgroundColor: AppColors.accent,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(price, style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                Text(period, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: AppColors.accent, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(f, style: theme.textTheme.bodySmall)),
                    ],
                  ),
                )),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : () => _handlePaystackCheckout(title, amount, planCode),
                icon: const Icon(Icons.payment, size: 20),
                label: Text('Subscribe via Paystack', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isFeatured ? AppColors.accent : AppColors.surface,
                  foregroundColor: isFeatured ? Colors.white : AppColors.accent,
                  side: isFeatured ? null : const BorderSide(color: AppColors.accent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
