import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

/// Modal bottom sheet allowing buyers and agents to submit a formal Letter of Intent (LOI) / Digital Offer
class DigitalOfferModal extends StatefulWidget {
  final Property property;
  final Function({
    required double offerPrice,
    required double initialDeposit,
    required String paymentTerms,
    required String specialConditions,
    required String signatureName,
  }) onSubmitOffer;

  const DigitalOfferModal({
    super.key,
    required this.property,
    required this.onSubmitOffer,
  });

  static Future<void> show(
    BuildContext context, {
    required Property property,
    required Function({
      required double offerPrice,
      required double initialDeposit,
      required String paymentTerms,
      required String specialConditions,
      required String signatureName,
    }) onSubmitOffer,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DigitalOfferModal(
        property: property,
        onSubmitOffer: onSubmitOffer,
      ),
    );
  }

  @override
  State<DigitalOfferModal> createState() => _DigitalOfferModalState();
}

class _DigitalOfferModalState extends State<DigitalOfferModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _offerPriceController;
  late final TextEditingController _depositController;
  late final TextEditingController _conditionsController;
  late final TextEditingController _signatureController;

  String _selectedPaymentTerm = 'outright'; // 'outright', 'installment_3m', 'installment_6m', 'installment_12m'
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _offerPriceController = TextEditingController(text: widget.property.price.toStringAsFixed(0));
    final defaultDeposit = (widget.property.price * 0.2).toStringAsFixed(0);
    _depositController = TextEditingController(text: defaultDeposit);
    _conditionsController = TextEditingController();
    _signatureController = TextEditingController();
  }

  @override
  void dispose() {
    _offerPriceController.dispose();
    _depositController.dispose();
    _conditionsController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final offerPrice = double.tryParse(_offerPriceController.text.replaceAll(',', '').trim()) ?? widget.property.price;
    final deposit = double.tryParse(_depositController.text.replaceAll(',', '').trim()) ?? 0;

    setState(() => _isSubmitting = true);

    widget.onSubmitOffer(
      offerPrice: offerPrice,
      initialDeposit: deposit,
      paymentTerms: _selectedPaymentTerm,
      specialConditions: _conditionsController.text.trim(),
      signatureName: _signatureController.text.trim(),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle Bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.draw_rounded, color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Submit Formal Digital Offer',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                        ),
                        Text(
                          widget.property.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Guide Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Listing Price: ${currencyFormat.format(widget.property.price)}. Enter your proposed purchase terms below.',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Offer Amount Field
              TextFormField(
                controller: _offerPriceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration(
                  label: 'Proposed Offer Price (₦)',
                  icon: Icons.monetization_on_outlined,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Offer price is required';
                  final numVal = double.tryParse(val.replaceAll(',', '').trim());
                  if (numVal == null || numVal <= 0) return 'Enter a valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Initial Deposit Field
              TextFormField(
                controller: _depositController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration(
                  label: 'Proposed Reservation Deposit (₦)',
                  icon: Icons.account_balance_wallet_outlined,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Deposit amount is required';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Payment Terms Dropdown
              DropdownButtonFormField<String>(
                value: _selectedPaymentTerm,
                decoration: _inputDecoration(
                  label: 'Payment Schedule',
                  icon: Icons.calendar_month_outlined,
                ),
                items: const [
                  DropdownMenuItem(value: 'outright', child: Text('Outright Payment (100%)')),
                  DropdownMenuItem(value: 'installment_3m', child: Text('3 Months Installment Plan')),
                  DropdownMenuItem(value: 'installment_6m', child: Text('6 Months Installment Plan')),
                  DropdownMenuItem(value: 'installment_12m', child: Text('12 Months Installment Plan')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPaymentTerm = val);
                },
              ),
              const SizedBox(height: 14),

              // Special Conditions Field
              TextFormField(
                controller: _conditionsController,
                maxLines: 2,
                decoration: _inputDecoration(
                  label: 'Contingencies / Special Conditions (Optional)',
                  icon: Icons.notes_rounded,
                ),
              ),
              const SizedBox(height: 16),

              // E-Signature / Name Sign-off
              TextFormField(
                controller: _signatureController,
                decoration: _inputDecoration(
                  label: 'Digital Signature (Type Full Legal Name)',
                  icon: Icons.edit_document,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Legal signature name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      : const Text(
                          'Sign & Submit Formal Offer',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, required IconData icon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.textTertiary),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border),
      ),
    );
  }
}
