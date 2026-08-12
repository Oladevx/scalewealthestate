import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/providers/transaction_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';
import 'package:scalewealthestate/widgets/empty_state.dart';

class TransactionListScreen extends ConsumerStatefulWidget {
  const TransactionListScreen({super.key});

  @override
  ConsumerState<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends ConsumerState<TransactionListScreen> {
  final _searchController = TextEditingController();
  TransactionStatus? _statusFilter;
  DateTimeRange? _dateRangeFilter;
  String? _propertyFilter;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transactionProvider);
    final properties = ref.watch(propertyProvider).properties;
    final leads = ref.watch(leadProvider).leads;

    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    final filtered = state.transactions.where((t) {
      final property = properties.cast<Property?>().firstWhere((p) => p?.id == t.propertyId, orElse: () => null);
      final lead = leads.cast<Lead?>().firstWhere((l) => l?.id == t.leadId, orElse: () => null);

      final propTitle = property?.title.toLowerCase() ?? '';
      final buyerName = lead?.buyerName.toLowerCase() ?? '';

      final matchesSearch = _searchQuery.isEmpty ||
          propTitle.contains(_searchQuery) ||
          buyerName.contains(_searchQuery);

      final matchesStatus = _statusFilter == null || t.status == _statusFilter;

      final matchesProperty = _propertyFilter == null || t.propertyId == _propertyFilter;

      final matchesDate = _dateRangeFilter == null ||
          (t.createdAt.isAfter(_dateRangeFilter!.start) &&
              t.createdAt.isBefore(_dateRangeFilter!.end.add(const Duration(days: 1))));

      return matchesSearch && matchesStatus && matchesProperty && matchesDate;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Deal Transactions', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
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

            // Search Bar & Filter Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search transactions by buyer or property...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textTertiary),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Filters Row
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Status Filter Chips
                  ChoiceChip(
                    label: const Text('All Statuses'),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...TransactionStatus.values.map((st) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(st.label),
                          selected: _statusFilter == st,
                          onSelected: (sel) => setState(() => _statusFilter = sel ? st : null),
                          selectedColor: st.color.withValues(alpha: 0.2),
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Transactions List
            if (state.isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (filtered.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No deal transactions found',
                description: 'Transactions auto-generate when leads reach closed stage.',
                actionLabel: 'Reset Filters',
                onActionPressed: () => setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _statusFilter = null;
                  _propertyFilter = null;
                  _dateRangeFilter = null;
                }),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final transaction = filtered[index];
                  final property = properties.cast<Property?>().firstWhere((p) => p?.id == transaction.propertyId, orElse: () => null);
                  final lead = leads.cast<Lead?>().firstWhere((l) => l?.id == transaction.leadId, orElse: () => null);

                  return InkWell(
                    onTap: () => context.push('/admin/transactions/${transaction.id}'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Row: Buyer Name & Status Badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                lead?.buyerName ?? 'Buyer Deal',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                                  style: TextStyle(
                                    color: transaction.status.color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            property?.title ?? 'Property Deal',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 12),

                          // Price Breakdown Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Agreed Price', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                                  Text(currency.format(transaction.agreedPrice), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Paid to Date', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                                  Text(currency.format(transaction.totalPaid), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 14)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Balance Due', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                                  Text(currency.format(transaction.balanceDue), style: TextStyle(fontWeight: FontWeight.bold, color: transaction.balanceDue > 0 ? AppColors.error : AppColors.textSecondary, fontSize: 14)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
