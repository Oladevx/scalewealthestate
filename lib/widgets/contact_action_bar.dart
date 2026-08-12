import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

class ContactActionBar extends StatelessWidget {
  final String? phone;
  final String? email;

  const ContactActionBar({
    super.key,
    this.phone,
    this.email,
  });

  Future<void> _makeCall(BuildContext context) async {
    if (phone == null || phone!.trim().isEmpty) return;
    final Uri url = Uri.parse('tel:${phone!.replaceAll(' ', '')}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (!context.mounted) return;
      _copyToClipboard(context, phone!, 'Phone number copied');
    }
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    if (phone == null || phone!.trim().isEmpty) return;
    var cleanPhone = phone!.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanPhone.startsWith('0')) {
      cleanPhone = '234${cleanPhone.substring(1)}';
    } else if (cleanPhone.startsWith('+')) {
      cleanPhone = cleanPhone.substring(1);
    }
    final Uri url = Uri.parse('https://wa.me/$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!context.mounted) return;
      _copyToClipboard(context, phone!, 'Phone number copied');
    }
  }

  Future<void> _sendEmail(BuildContext context) async {
    if (email == null || email!.trim().isEmpty) return;
    final Uri url = Uri.parse('mailto:${email!.trim()}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (!context.mounted) return;
      _copyToClipboard(context, email!, 'Email address copied');
    }
  }

  Future<void> _sendSms(BuildContext context) async {
    if (phone == null || phone!.trim().isEmpty) return;
    final Uri url = Uri.parse('sms:${phone!.replaceAll(' ', '')}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (!context.mounted) return;
      _copyToClipboard(context, phone!, 'Phone number copied');
    }
  }

  void _copyToClipboard(BuildContext context, String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = phone != null && phone!.trim().isNotEmpty;
    final hasEmail = email != null && email!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Call Button
          _ActionButton(
            icon: Icons.phone_rounded,
            label: 'Call',
            color: Colors.blue,
            onTap: hasPhone ? () => _makeCall(context) : null,
          ),
          // WhatsApp Button
          _ActionButton(
            icon: Icons.chat_bubble_rounded,
            label: 'WhatsApp',
            color: const Color(0xFF25D366),
            onTap: hasPhone ? () => _openWhatsApp(context) : null,
          ),
          // SMS Button
          _ActionButton(
            icon: Icons.sms_rounded,
            label: 'SMS',
            color: Colors.orange,
            onTap: hasPhone ? () => _sendSms(context) : null,
          ),
          // Email Button
          _ActionButton(
            icon: Icons.email_rounded,
            label: 'Email',
            color: Colors.indigo,
            onTap: hasEmail ? () => _sendEmail(context) : null,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final displayColor = enabled ? color : AppColors.textTertiary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: displayColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: displayColor, size: 18),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: enabled ? AppColors.textPrimary : AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
