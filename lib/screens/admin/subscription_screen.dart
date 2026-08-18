import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/paystack_service.dart';
import 'package:scalewealthestate/services/paystack_checkout_helper.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _isProcessing = false;

  Future<void> _handlePaystackCheckout({
    required String planTitle,
    required double amount,
    required String planCode,
    required String tierKey,
  }) async {
    final authState = ref.read(authProvider);
    final profile = authState.profile;
    final company = authState.company;
    final email = profile?.email ?? company?.email ?? 'agency@scalewealth.com';

    setState(() => _isProcessing = true);

    try {
      if (kIsWeb) {
        final refCode = 'SUB_${company?.id.substring(0, 8) ?? 'AGY'}_${DateTime.now().millisecondsSinceEpoch}';
        final amountInKobo = (amount * 100).toInt();

        final result = await openPaystackPopup(
          publicKey: PaystackService.publicKey,
          email: email,
          amountInKobo: amountInKobo,
          reference: refCode,
          planName: planTitle,
        );

        if (result['success'] == true) {
          final txRef = result['reference'] as String? ?? refCode;

          // Upgrade company subscription in database
          if (company != null) {
            final now = DateTime.now();
            final expiresAt = now.add(const Duration(days: 30));
            int? leadLimit;
            if (tierKey == 'starter') leadLimit = 2000;
            if (tierKey == 'growth') leadLimit = 5000;
            if (tierKey == 'enterprise') leadLimit = 100000;

            await ref.read(supabaseServiceProvider).updateCompanySubscription(
              company.id,
              tier: tierKey,
              status: 'active',
              expiresAt: expiresAt,
              customLeadLimit: leadLimit,
            );

            // Reload user session & company profile to update UI immediately
            await ref.read(authProvider.notifier).loadCurrentUser();
          }

          if (mounted) {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.success, size: 28),
                    SizedBox(width: 10),
                    Text('Subscription Active!'),
                  ],
                ),
                content: Text(
                  'Your payment was successful!\n\nReference: $txRef\nYour agency has been upgraded to the $planTitle.',
                  style: const TextStyle(fontSize: 14),
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Great!'),
                  ),
                ],
              ),
            );
          }
        } else if (result['cancelled'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Payment modal closed.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message'] ?? 'Payment initialization failed.'),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } else {
        // Native mobile fallback via Paystack API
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
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(res['message'] ?? 'Paystack error.'),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final company = ref.watch(authProvider).company;
    final currentTier = company?.subscriptionTier.toLowerCase() ?? 'free';
    final currentStatus = company?.subscriptionStatus.toUpperCase() ?? 'ACTIVE';

    String currentPlanLabel = 'Starter Plan';
    if (currentTier == 'growth') currentPlanLabel = 'Growth Agency Plan';
    if (currentTier == 'enterprise') currentPlanLabel = 'Enterprise Unlimited Plan';
    if (currentTier == 'free' || currentTier == 'basic') currentPlanLabel = 'Basic / Free Plan';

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
                side: const BorderSide(color: AppColors.accent, width: 1.5),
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
                          Text('Current Plan: $currentPlanLabel', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          Text('Renews automatically via Paystack', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(currentStatus, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                      backgroundColor: currentStatus == 'ACTIVE' ? Colors.green : Colors.orange,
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
              tierKey: 'starter',
              isCurrent: currentTier == 'starter' || currentTier == 'basic',
              features: [
                '2,000 Leads Max Capacity',
                'Up to 5 Staff / Partner Agents',
                'Basic Document Generator',
                'Standard Support & Billing',
              ],
            ),
            const SizedBox(height: 16),
            _buildPlanCard(
              title: 'Growth Agency Plan',
              price: '₦50,000',
              period: '/ month',
              amount: 50000,
              planCode: 'PLN_growth_50k',
              tierKey: 'growth',
              isFeatured: true,
              isCurrent: currentTier == 'growth',
              features: [
                '5,000 Leads Max Capacity',
                'Up to 25 Staff / Partner Agents',
                'Bulk SMS & Bulk Email Tools',
                'Staff Academy & Certification Exams',
                'Paystack Automated Billing',
              ],
            ),
            const SizedBox(height: 16),
            _buildPlanCard(
              title: 'Enterprise Unlimited Plan',
              price: '₦100,000',
              period: '/ month',
              amount: 100000,
              planCode: 'PLN_enterprise_100k',
              tierKey: 'enterprise',
              isCurrent: currentTier == 'enterprise',
              features: [
                'Unlimited Leads Capacity',
                'Unlimited Staff, Agents & Managers',
                'Custom White-Label Branding',
                'Dedicated Account Infrastructure',
                '24/7 Priority Support',
              ],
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
    required String tierKey,
    required List<String> features,
    bool isFeatured = false,
    bool isCurrent = false,
  }) {
    final theme = Theme.of(context);

    return Card(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCurrent ? AppColors.success : (isFeatured ? AppColors.accent : AppColors.border),
          width: (isFeatured || isCurrent) ? 2 : 1,
        ),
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
                if (isCurrent)
                  Chip(
                    label: const Text('CURRENT PLAN', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    backgroundColor: AppColors.success,
                  )
                else if (isFeatured)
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
                onPressed: (_isProcessing || isCurrent)
                    ? null
                    : () => _handlePaystackCheckout(
                          planTitle: title,
                          amount: amount,
                          planCode: planCode,
                          tierKey: tierKey,
                        ),
                icon: Icon(isCurrent ? Icons.check_circle_outline : Icons.payment, size: 20),
                label: Text(
                  isCurrent ? 'Current Active Plan' : 'Subscribe via Paystack',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCurrent
                      ? AppColors.surfaceVariant
                      : (isFeatured ? AppColors.accent : AppColors.surface),
                  foregroundColor: isCurrent
                      ? AppColors.textSecondary
                      : (isFeatured ? Colors.white : AppColors.accent),
                  side: (isFeatured || isCurrent) ? null : const BorderSide(color: AppColors.accent),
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
