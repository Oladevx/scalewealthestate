import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';

/// Help Center & FAQ page.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  final List<Map<String, String>> _faqs = [
    {
      'question': 'How do I invite agents or staff to my agency portal?',
      'answer': 'Go to Admin Dashboard -> Invite Staff. Enter their email address and select their role (Manager or Marketer/Staff). They will receive an instant registration link.',
    },
    {
      'question': 'How does Paystack subscription billing work?',
      'answer': 'Subscriptions renew automatically every 30 days via Paystack. You can change or cancel your subscription plan at any time from Admin Dashboard -> Subscriptions.',
    },
    {
      'question': 'How do affiliate partners earn commissions?',
      'answer': 'Each partner gets a unique referral code and property landing page link. When buyers register or book inspections through their link, leads are automatically attributed to that partner.',
    },
    {
      'question': 'Can I send Bulk SMS and Emails to my leads?',
      'answer': 'Yes! Agency Admins and Staff on Growth and Enterprise plans can access the Bulk Messaging tab to broadcast SMS via Termii API and Emails via Resend API.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filteredFaqs = _faqs.where((faq) {
      final q = faq['question']!.toLowerCase();
      final a = faq['answer']!.toLowerCase();
      final search = _query.toLowerCase();
      return q.contains(search) || a.contains(search);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Help & FAQ Center', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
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
            TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: 'Search help articles & FAQs...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Frequently Asked Questions', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...filteredFaqs.map((faq) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: ExpansionTile(
                    title: Text(faq['question']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(faq['answer']!, style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
