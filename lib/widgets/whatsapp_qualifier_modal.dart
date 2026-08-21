import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

enum WhatsAppFunnelType {
  instantWelcome(
    '🔥 60s Speed-to-Lead Welcome',
    'Instant greeting, digital brochure & drone video walkthrough',
    Icons.bolt_rounded,
    Color(0xFF059669),
  ),
  budgetQualifier(
    '🎯 Budget & Timeline Qualifier',
    'Filters high-intent buyers from window-shoppers with 3 questions',
    Icons.filter_alt_rounded,
    Color(0xFF2563EB),
  ),
  inspectionPass(
    '🚐 Site Inspection & Pickup Pass',
    'Coordinates free company bus pickup / site meeting coordinates',
    Icons.directions_bus_rounded,
    Color(0xFFD97706),
  ),
  offerAndWire(
    '🏛️ Offer Letter & Bank Wire Info',
    'Sends formal deal terms and dedicated virtual account NUBAN',
    Icons.account_balance_rounded,
    Color(0xFF7C3AED),
  );

  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const WhatsAppFunnelType(this.title, this.description, this.icon, this.color);
}

class WhatsAppQualifierModal extends StatefulWidget {
  final Lead lead;
  final Property? property;
  final String companyName;
  final VoidCallback? onMessageDispatched;

  const WhatsAppQualifierModal({
    super.key,
    required this.lead,
    this.property,
    required this.companyName,
    this.onMessageDispatched,
  });

  static void show(
    BuildContext context, {
    required Lead lead,
    Property? property,
    required String companyName,
    VoidCallback? onMessageDispatched,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WhatsAppQualifierModal(
        lead: lead,
        property: property,
        companyName: companyName,
        onMessageDispatched: onMessageDispatched,
      ),
    );
  }

  @override
  State<WhatsAppQualifierModal> createState() => _WhatsAppQualifierModalState();
}

class _WhatsAppQualifierModalState extends State<WhatsAppQualifierModal> {
  WhatsAppFunnelType _selectedFunnel = WhatsAppFunnelType.instantWelcome;
  late TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController(text: _generateTemplateMessage(_selectedFunnel));
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _generateTemplateMessage(WhatsAppFunnelType type) {
    final buyerName = widget.lead.buyerName.isNotEmpty ? widget.lead.buyerName : 'there';
    final propTitle = widget.property?.title ?? 'our premium property development';
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final propPrice = widget.property != null ? currency.format(widget.property!.price) : '₦18,000,000';
    final company = widget.companyName.isNotEmpty ? widget.companyName : 'ScaleWealth Estate';

    switch (type) {
      case WhatsAppFunnelType.instantWelcome:
        return '''
Hello $buyerName! 👋

Thank you for your interest in *$propTitle* with *$company*.

📄 I've attached your digital property brochure and layout plan here.
🎥 You can also preview the aerial drone walkthrough here: ${widget.property?.videoUrl ?? 'https://youtu.be/sample'}

Are you considering this acquisition for *personal residential living* or as a *high-yield capital investment*?
''';

      case WhatsAppFunnelType.budgetQualifier:
        return '''
Hi $buyerName, to help you secure the ideal plot/unit at *$propTitle* ($propPrice), could you kindly confirm your preferences:

1️⃣ *Plot Size:* 300 SQM (Half Plot) or 500 SQM (Full Plot)?
2️⃣ *Payment Plan:* Outright purchase or our 12-Month 0% Interest Installment Plan?
3️⃣ *Timeline:* Are you looking to close within 30 days or in the next quarter?

Reply with your preferred options (e.g. "500 SQM, Installment") so I can reserve your allocation.
''';

      case WhatsAppFunnelType.inspectionPass:
        return '''
🏛️ *SITE INSPECTION CONFIRMATION & PASS*
━━━━━━━━━━━━━━━━━━━━
📌 *Property:* $propTitle
👤 *Visitor:* $buyerName
📍 *Location:* ${widget.property?.location ?? 'Lekki-Epe Expressway corridor'}

🚐 *Free Company Pickup:* Available from our office Hub (10:00 AM & 1:00 PM).
🚗 *Direct Site Meeting:* Please request our Google Maps pin when driving directly.

Kindly reply *"CONFIRM"* with your preferred inspection date so we can assign an executive inspection escort for you.
''';

      case WhatsAppFunnelType.offerAndWire:
        return '''
🏛️ *OFFICIAL PROVISIONAL OFFER & ALLOCATION*
━━━━━━━━━━━━━━━━━━━━
Dear $buyerName,

We are pleased to issue your provisional allocation for *$propTitle*.

💰 *Investment Value:* $propPrice
📋 *Title:* Certificate of Occupancy (C of O) & Registered Survey
⚡ *Status:* Ready for immediate allocation

Please let me know if you would like me to dispatch the formal signed Offer Letter and dedicated wire transfer invoice to your email (${widget.lead.buyerEmail ?? 'on file'}).
''';
    }
  }

  Future<void> _launchWhatsApp() async {
    final phone = widget.lead.buyerPhone;
    String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0') && cleanPhone.length == 11) {
      cleanPhone = '234${cleanPhone.substring(1)}';
    }

    final message = _messageController.text;
    final url = cleanPhone.isNotEmpty
        ? 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}'
        : 'https://wa.me/?text=${Uri.encodeComponent(message)}';

    final uri = Uri.parse(url);
    Navigator.pop(context);
    widget.onMessageDispatched?.call();

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFF25D366).withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.chat_rounded, color: Color(0xFF25D366), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WhatsApp Speed-to-Lead Qualifier', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('To: ${widget.lead.buyerName} (${widget.lead.buyerPhone})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Conversational Funnel Template', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                  const SizedBox(height: 12),

                  // Template Selector Grid
                  Column(
                    children: WhatsAppFunnelType.values.map((funnel) {
                      final isSelected = _selectedFunnel == funnel;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedFunnel = funnel;
                            _messageController.text = _generateTemplateMessage(funnel);
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected ? funnel.color.withValues(alpha: 0.08) : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSelected ? funnel.color : AppColors.border, width: isSelected ? 1.5 : 1),
                          ),
                          child: Row(
                            children: [
                              Icon(funnel.icon, color: funnel.color, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(funnel.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isSelected ? funnel.color : AppColors.textPrimary)),
                                    Text(funnel.description, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              if (isSelected) Icon(Icons.check_circle_rounded, color: funnel.color, size: 18),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Editable Message Preview
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Message Preview & Customization', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _messageController.text));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message copied to clipboard!')));
                        },
                        icon: const Icon(Icons.copy_rounded, size: 14),
                        label: const Text('Copy', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _messageController,
                    maxLines: 8,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: AppColors.surfaceVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _launchWhatsApp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Open in WhatsApp & Dispatch', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
