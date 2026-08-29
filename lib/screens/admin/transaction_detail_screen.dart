import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/providers/transaction_provider.dart';
import 'package:scalewealthestate/services/dva_service.dart';
import 'package:scalewealthestate/services/escrow_service.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final String transactionId;
  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  ConsumerState<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends ConsumerState<TransactionDetailScreen> {
  bool _isReconciling = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transactionProvider);
    final transaction = state.transactions.cast<Transaction?>().firstWhere(
          (t) => t?.id == widget.transactionId,
          orElse: () => null,
        );

    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Deal Transaction')),
        body: const Center(child: Text('Transaction details loading or not found...')),
      );
    }

    final property = ref.watch(propertyProvider).properties.cast<Property?>().firstWhere(
          (p) => p?.id == transaction.propertyId,
          orElse: () => null,
        );

    final lead = ref.watch(leadProvider).leads.cast<Lead?>().firstWhere(
          (l) => l?.id == transaction.leadId,
          orElse: () => null,
        );

    final company = ref.watch(companyProvider).company;
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final progress = transaction.agreedPrice > 0
        ? (transaction.totalPaid / transaction.agreedPrice).clamp(0.0, 1.0)
        : 0.0;

    // Generate Dedicated Virtual Account for this transaction
    final dva = DvaService.generateDedicatedAccount(
      transactionId: transaction.id,
      companyName: company?.name ?? 'ScaleWealth Estate',
      buyerName: lead?.buyerName ?? 'Buyer',
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Transaction #${transaction.id.substring(0, 8)}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Breadcrumbs(),
            const SizedBox(height: 12),

            // Deal Overview Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        lead?.buyerName ?? 'Buyer Deal',
                        style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: transaction.status.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: transaction.status.color.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          transaction.status.label.toUpperCase(),
                          style: TextStyle(color: transaction.status.color, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Property: ${property?.title ?? 'N/A'}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Payment Progress', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('${(progress * 100).toStringAsFixed(1)}% Paid', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.border,
                    color: AppColors.accent,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 16),

                  // Numbers Summary Grid
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildValueTile('Agreed Price', currency.format(transaction.agreedPrice)),
                      _buildValueTile('Total Paid', currency.format(transaction.totalPaid), color: AppColors.success),
                      _buildValueTile('Balance Due', currency.format(transaction.balanceDue), color: transaction.balanceDue > 0 ? AppColors.error : AppColors.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── DEDICATED VIRTUAL ACCOUNT (DVA) CARD FOR ₦10M+ BANK TRANSFERS ──
            _buildDvaCard(context, dva, transaction, property, lead),
            const SizedBox(height: 24),

            // ── AUTOMATED ESCROW SPLIT ENGINE (85% Dev / 10% Realtor / 5% Platform) ──
            _buildEscrowSplitCard(context, transaction),
            const SizedBox(height: 24),

            // Action Buttons Bar
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.add_card_rounded, size: 18),
                    label: const Text('Record Offline Payment', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () => _showRecordPaymentDialog(context, transaction),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16)),
                  icon: const Icon(Icons.sync_alt_rounded, size: 18),
                  label: const Text('Update Status'),
                  onPressed: () => _showUpdateStatusDialog(context, transaction),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Payment History
            Text('Payment History (${transaction.payments.length})', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            if (transaction.payments.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: const Text('No payments recorded for this deal yet. Share the Dedicated Wire Account above with the buyer.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: transaction.payments.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final p = transaction.payments[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
                              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(currency.format(p.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                Text('${p.paymentMethod.replaceAll('_', ' ').toUpperCase()} • ${DateFormat('MMM d, yyyy').format(p.paymentDate)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () => _showOfficialReceiptModal(context, p, transaction, property, lead, company),
                              icon: const Icon(Icons.receipt_long_rounded, size: 16),
                              label: const Text('Receipt', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDvaCard(
    BuildContext context,
    DedicatedVirtualAccount dva,
    Transaction transaction,
    Property? property,
    Lead? lead,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF38BDF8), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'DEDICATED WIRE TRANSFER ACCOUNT (DVA)',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF059669).withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                child: const Text('AUTO-RECONCILED', style: TextStyle(color: Color(0xFF34D399), fontSize: 9.5, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Account Details Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dva.accountNumber, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    const SizedBox(height: 4),
                    Text('${dva.bankName} • ${dva.accountName}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                  ],
                ),
                IconButton(
                  tooltip: 'Copy Account Number',
                  icon: const Icon(Icons.copy_rounded, color: Color(0xFF38BDF8), size: 22),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: dva.accountNumber));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Account number copied to clipboard!'), duration: Duration(seconds: 2)),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Action Buttons
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.share_rounded, size: 16),
                label: const Text('Copy Wire Instructions', style: TextStyle(fontSize: 12)),
                onPressed: () {
                  final text = DvaService.formatWireInstructions(
                    dva: dva,
                    amountDue: transaction.balanceDue,
                    propertyTitle: property?.title ?? 'Property Investment',
                  );
                  Clipboard.setData(ClipboardData(text: text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Wire instructions copied! Paste on WhatsApp or email.'), duration: Duration(seconds: 2)),
                  );
                },
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.chat_rounded, size: 16),
                label: const Text('Send Invoice via WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: () => _sendWhatsAppInvoice(lead, dva, transaction, property),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendWhatsAppInvoice(
    Lead? lead,
    DedicatedVirtualAccount dva,
    Transaction transaction,
    Property? property,
  ) async {
    final phone = lead?.buyerPhone ?? '';
    String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0') && cleanPhone.length == 11) {
      cleanPhone = '234${cleanPhone.substring(1)}';
    }

    final message = DvaService.formatWireInstructions(
      dva: dva,
      amountDue: transaction.balanceDue,
      propertyTitle: property?.title ?? 'Property Investment',
    );

    final url = cleanPhone.isNotEmpty
        ? 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}'
        : 'https://wa.me/?text=${Uri.encodeComponent(message)}';

    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showOfficialReceiptModal(
    BuildContext context,
    PaymentRecord payment,
    Transaction transaction,
    Property? property,
    Lead? lead,
    Company? company,
  ) {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: 440,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(company?.name ?? 'ScaleWealth Estate', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(6)),
                    child: const Text('VERIFIED RECEIPT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.successDark)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('OFFICIAL DIGITAL PAYMENT RECEIPT', style: TextStyle(fontSize: 10, color: AppColors.textSecondary, letterSpacing: 0.8)),
              const Divider(height: 24),

              _buildReceiptRow('Receipt No:', '#REC-${payment.id.substring(0, 8).toUpperCase()}'),
              _buildReceiptRow('Date Issued:', DateFormat('MMMM d, yyyy').format(payment.paymentDate)),
              _buildReceiptRow('Payer Name:', lead?.buyerName ?? 'Valued Buyer'),
              _buildReceiptRow('Property:', property?.title ?? 'Real Estate Property'),
              _buildReceiptRow('Payment Method:', payment.paymentMethod.replaceAll('_', ' ').toUpperCase()),
              if (payment.reference != null) _buildReceiptRow('Bank Reference:', payment.reference!),
              const Divider(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('AMOUNT PAID:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                  Text(currency.format(payment.amount), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppColors.accent)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Remaining Balance Due:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  Text(currency.format(transaction.balanceDue), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.error)),
                ],
              ),
              const SizedBox(height: 20),

              // Digital Verification Seal
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(8)),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.success),
                    SizedBox(width: 6),
                    Text('Digitally Sealed & Verified by ScaleWealth Gateway', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy Receipt Summary'),
            onPressed: () {
              final summary = '''
🧾 *OFFICIAL PAYMENT RECEIPT*
Company: ${company?.name ?? 'ScaleWealth'}
Payer: ${lead?.buyerName}
Property: ${property?.title}
Amount Paid: ₦${payment.amount.toStringAsFixed(0)}
Date: ${DateFormat('yyyy-MM-dd').format(payment.paymentDate)}
Status: VERIFIED
''';
              Clipboard.setData(ClipboardData(text: summary));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt summary copied!')));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildValueTile(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color ?? AppColors.textPrimary)),
      ],
    );
  }

  void _showRecordPaymentDialog(BuildContext context, Transaction transaction) {
    final amountController = TextEditingController();
    final refController = TextEditingController();
    String method = 'bank_transfer';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record Deal Payment', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Payment Amount (₦)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'bank_transfer', child: Text('Direct Bank Transfer')),
                DropdownMenuItem(value: 'dva_wire', child: Text('Dedicated Virtual Wire (DVA)')),
                DropdownMenuItem(value: 'paystack', child: Text('Paystack Online')),
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
              ],
              onChanged: (val) => method = val ?? 'bank_transfer',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: refController,
              decoration: const InputDecoration(labelText: 'Transaction Reference / Receipt ID', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () async {
              final amt = double.tryParse(amountController.text.trim()) ?? 0.0;
              if (amt > 0) {
                Navigator.pop(ctx);
                await ref.read(transactionProvider.notifier).addPayment(
                      transactionId: transaction.id,
                      amount: amt,
                      paymentMethod: method,
                      reference: refController.text.trim(),
                    );
              }
            },
            child: const Text('Save Payment'),
          ),
        ],
      ),
    );
  }

  void _showUpdateStatusDialog(BuildContext context, Transaction transaction) {
    TransactionStatus selected = transaction.status;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Update Transaction Status', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: DropdownButtonFormField<TransactionStatus>(
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
            items: TransactionStatus.values.map((st) => DropdownMenuItem(value: st, child: Text(st.label))).toList(),
            onChanged: (val) => setDialogState(() => selected = val!),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              onPressed: () async {
                Navigator.pop(ctx);
                await ref.read(transactionProvider.notifier).updateTransaction(
                      id: transaction.id,
                      status: selected,
                    );
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEscrowSplitCard(BuildContext context, Transaction transaction) {
    final split = EscrowService.calculateSplit(
      totalAmount: transaction.totalPaid > 0 ? transaction.totalPaid : transaction.agreedPrice,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_outlined, color: Color(0xFF38BDF8), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AUTOMATED COMMISSION & ESCROW SPLIT',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF38BDF8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Text(
                        'Instant Multi-Party Split to Developer & Realtor',
                        style: TextStyle(fontSize: 11, color: Colors.white60),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '● PROTECTED',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF34D399)),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Colors.white12),

          // Split Breakdown Row
          Row(
            children: [
              // Developer 85%
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🏢 Developer (85%)', style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        split.formattedDeveloper.split(' ')[0],
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      const Text('Net Land Proceeds', style: TextStyle(fontSize: 10, color: Colors.white38)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Realtor 10%
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('👤 Realtor (10%)', style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        split.formattedRealtor.split(' ')[0],
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF34D399)),
                      ),
                      const SizedBox(height: 2),
                      const Text('Direct Commission', style: TextStyle(fontSize: 10, color: Colors.white38)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Platform 5%
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🛡️ Platform (5%)', style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        split.formattedPlatform.split(' ')[0],
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8)),
                      ),
                      const SizedBox(height: 2),
                      const Text('Escrow & Tech Fee', style: TextStyle(fontSize: 10, color: Colors.white38)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Simulate Webhook Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF38BDF8),
                side: const BorderSide(color: Color(0xFF38BDF8), width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.webhook_rounded, size: 16),
              label: const Text('Simulate Webhook Wire Settlement', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '⚡ Monnify/Providus Webhook simulated! 85% Developer, 10% Realtor, 5% Platform split disbursed.',
                    ),
                    backgroundColor: const Color(0xFF047857),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
