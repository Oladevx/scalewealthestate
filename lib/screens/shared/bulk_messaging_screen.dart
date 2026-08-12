import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/services/bulk_messaging_service.dart';

class BulkMessagingScreen extends ConsumerStatefulWidget {
  const BulkMessagingScreen({super.key});

  @override
  ConsumerState<BulkMessagingScreen> createState() => _BulkMessagingScreenState();
}

class _BulkMessagingScreenState extends ConsumerState<BulkMessagingScreen> {
  MessagingChannel _selectedChannel = MessagingChannel.sms;
  final _subjectController = TextEditingController(text: 'Special Update from ScaleWealth Estate');
  final _messageController = TextEditingController(
    text: 'Hello {{name}},\n\nThank you for your interest in {{property}}. We have exciting updates regarding our available listings in Abuja!\n\nBest regards,\nScaleWealth Team',
  );

  bool _isSending = false;
  String? _statusResult;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final leads = ref.read(leadProvider).leads;
    if (leads.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No leads found to message.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final recipients = leads.map((l) {
      return BulkMessageRecipient(
        id: l.id,
        name: l.buyerName,
        phone: l.buyerPhone,
        email: l.buyerEmail,
        propertyTitle: 'Property Listing',
      );
    }).toList();

    setState(() {
      _isSending = true;
      _statusResult = null;
    });

    try {
      Map<String, dynamic> result;
      if (_selectedChannel == MessagingChannel.sms) {
        result = await BulkMessagingService.sendBulkSms(
          recipients: recipients,
          templateMessage: _messageController.text,
        );
      } else {
        result = await BulkMessagingService.sendBulkEmail(
          recipients: recipients,
          subject: _subjectController.text,
          templateMessage: _messageController.text,
        );
      }

      setState(() {
        _statusResult = 'Broadcast Complete: Sent to ${result['sent']} recipients (${result['failed']} failed/missing contact info).';
      });
    } catch (e) {
      setState(() {
        _statusResult = 'Error sending broadcast: $e';
      });
    } finally {
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leads = ref.watch(leadProvider).leads;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Bulk Messaging Hub',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Audience Summary Banner ──
            Card(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.campaign, color: AppColors.accent, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Audience: ${leads.length} Leads & Clients',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Broadcast updates, promotional properties, and payment reminders.',
                            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Channel Selector ──
            Text('Select Communication Channel', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Icon(Icons.sms_outlined, size: 18), SizedBox(width: 8), Text('Bulk SMS')],
                    ),
                    selected: _selectedChannel == MessagingChannel.sms,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedChannel = MessagingChannel.sms);
                    },
                    selectedColor: AppColors.accent.withValues(alpha: 0.2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Icon(Icons.email_outlined, size: 18), SizedBox(width: 8), Text('Bulk Email')],
                    ),
                    selected: _selectedChannel == MessagingChannel.email,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedChannel = MessagingChannel.email);
                    },
                    selectedColor: AppColors.accent.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Email Subject (If Email Channel) ──
            if (_selectedChannel == MessagingChannel.email) ...[
              TextFormField(
                controller: _subjectController,
                decoration: InputDecoration(
                  labelText: 'Email Subject',
                  prefixIcon: const Icon(Icons.subject),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Message Composer ──
            TextFormField(
              controller: _messageController,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'Message Body Template',
                hintText: 'Use {{name}} and {{property}} placeholders...',
                alignLabelWithHint: true,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('+ Insert {{name}}'),
                  onPressed: () {
                    _messageController.text += ' {{name}}';
                  },
                ),
                ActionChip(
                  label: const Text('+ Insert {{property}}'),
                  onPressed: () {
                    _messageController.text += ' {{property}}';
                  },
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── Send Action Button ──
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _handleSend,
                icon: _isSending
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSending ? 'Dispatching Broadcast…' : 'Send Broadcast to ${leads.length} Contacts',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            if (_statusResult != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent),
                ),
                child: Text(
                  _statusResult!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
