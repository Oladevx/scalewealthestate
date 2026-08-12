import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/providers/transaction_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final String transactionId;
  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  ConsumerState<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends ConsumerState<TransactionDetailScreen> {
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

    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    final progress = transaction.agreedPrice > 0
        ? (transaction.totalPaid / transaction.agreedPrice).clamp(0.0, 1.0)
        : 0.0;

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

            // Action Buttons Bar
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.add_card_rounded, size: 18),
                    label: const Text('Record Payment', style: TextStyle(fontWeight: FontWeight.bold)),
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
                child: const Text('No payments recorded for this deal yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.payments_rounded, color: AppColors.success, size: 20),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(currency.format(p.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                Text('Method: ${p.paymentMethod.replaceAll('_', ' ').toUpperCase()} • ${DateFormat('MMM d, yyyy').format(p.paymentDate)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ],
                        ),
                        if (p.reference != null)
                          Text('Ref: ${p.reference}', style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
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
                DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer')),
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'paystack', child: Text('Paystack')),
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
}
