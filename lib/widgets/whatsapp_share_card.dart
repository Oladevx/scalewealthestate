import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

class WhatsAppShareCard extends StatelessWidget {
  final Property property;
  final Profile? agentProfile;

  const WhatsAppShareCard({
    super.key,
    required this.property,
    this.agentProfile,
  });

  String _generateWhatsAppMessage() {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final refCode = agentProfile?.referralCode ?? 'SWE-PARTNER';
    final agentName = agentProfile?.fullName ?? 'ScaleWealth Verified Realtor';
    final agentPhone = agentProfile?.phone ?? '';

    return '''
🏡 *${property.title.toUpperCase()}* — Verified Listing

📍 *Location:* ${property.location ?? 'Prime Corridors, Lagos'}
💰 *Price:* ${currency.format(property.price)}
📜 *Title:* Governor’s Consent / C of O (100% Free from Disputes)

✨ *Highlights:*
• Instant Plot Allocation & Survey Plan
• Gated Security & Modern Infrastructure
• Flexible Payment Installments Available

👉 *Click to View Photos, Video Tour & Reserve:*
https://scalewealthestate.web.app/#/properties/${property.id}?ref=$refCode

📞 *Contact Verified Realtor:* $agentName $agentPhone
''';
  }

  Future<void> _shareToWhatsApp(BuildContext context) async {
    final text = _generateWhatsAppMessage();
    final url = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📋 WhatsApp message copied to clipboard! Paste it directly to your client.'),
            backgroundColor: Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF25D366).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFF25D366),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '1-Click WhatsApp Client Share',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF065F46)),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Share photos, price & your referral link directly with buyers.',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            icon: const Icon(Icons.share_rounded, size: 16),
            label: const Text('Share', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            onPressed: () => _shareToWhatsApp(context),
          ),
        ],
      ),
    );
  }
}
