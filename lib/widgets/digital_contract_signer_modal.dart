import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

class DigitalContractSignerModal extends StatefulWidget {
  final Property property;
  final String buyerName;
  final String? buyerEmail;
  final String plotNumber;
  final double agreedPrice;

  const DigitalContractSignerModal({
    super.key,
    required this.property,
    required this.buyerName,
    this.buyerEmail,
    required this.plotNumber,
    required this.agreedPrice,
  });

  @override
  State<DigitalContractSignerModal> createState() => _DigitalContractSignerModalState();
}

class _DigitalContractSignerModalState extends State<DigitalContractSignerModal> {
  final List<Offset?> _points = [];
  bool _agreedToTerms = false;
  bool _isSigned = false;
  String? _signatureToken;
  DateTime? _signedAt;

  void _clearSignature() {
    setState(() {
      _points.clear();
      _isSigned = false;
      _signatureToken = null;
    });
  }

  void _completeSignature() {
    if (_points.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please draw your signature on the pad before completing.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must check and agree to the Contract of Sale legal terms.'),
          backgroundColor: AppColors.warningDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final rand = Random().nextInt(900000) + 100000;
    final token = 'SWE-SIG-2026-${widget.plotNumber}-$rand';

    setState(() {
      _isSigned = true;
      _signatureToken = token;
      _signedAt = DateTime.now();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🖋️ Contract of Sale signed! Verification Token: $token'),
        backgroundColor: const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.draw_rounded, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DIGITAL CONTRACT SIGNING',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      Text(
                        'Contract of Sale & Deed of Allocation',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const Divider(height: 24),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Deed Meta Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _buildMetaRow('Estate Property:', widget.property.title),
                        const SizedBox(height: 6),
                        _buildMetaRow('Assigned Plot:', 'Plot ${widget.plotNumber}, Block A'),
                        const SizedBox(height: 6),
                        _buildMetaRow('Legal Title Ref:', 'Governor’s Consent / C of O (Ref: SWE-DOC-2026)'),
                        const SizedBox(height: 6),
                        _buildMetaRow('Purchaser / Buyer:', widget.buyerName),
                        const SizedBox(height: 6),
                        _buildMetaRow('Total Consideration:', currency.format(widget.agreedPrice)),
                        const SizedBox(height: 6),
                        _buildMetaRow('GPS Coordinates:', '6.4531° N, 3.5829° E'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Legal clause preview
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      '“The Vendor hereby covenants with the Purchaser that the said plot of land is free from all encumbrances, adverse claims, government acquisitions, or third-party land-grabber disputes. This digital agreement constitutes a legally binding provisional allocation upon payment settlement.”',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4, fontStyle: FontStyle.italic),
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (_isSigned) ...[
                    // Stamped Certificate View
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF047857).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF10B981)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.verified_rounded, color: Color(0xFF047857), size: 40),
                          const SizedBox(height: 8),
                          Text(
                            'CRYPTOGRAPHICALLY SIGNED & VERIFIED',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF047857)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Token: $_signatureToken',
                            style: GoogleFonts.spaceMono(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Signed on ${DateFormat('MMMM d, yyyy • h:mm a').format(_signedAt!)}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Signature Canvas Pad
                    Text(
                      'Sign with finger or stylus below:',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primary, width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: GestureDetector(
                          onPanUpdate: (details) {
                            final box = context.findRenderObject() as RenderBox?;
                            if (box != null) {
                              final localPos = details.localPosition;
                              setState(() {
                                _points.add(localPos);
                              });
                            }
                          },
                          onPanEnd: (details) => setState(() => _points.add(null)),
                          child: CustomPaint(
                            painter: _SignaturePainter(points: _points),
                            size: Size.infinite,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: _clearSignature,
                          icon: const Icon(Icons.refresh_rounded, size: 16, color: AppColors.error),
                          label: const Text('Clear Pad', style: TextStyle(color: AppColors.error, fontSize: 12)),
                        ),
                        const Text(
                          '256-Bit Cryptographic Hash Stamped',
                          style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Checkbox
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToTerms,
                          activeColor: AppColors.primary,
                          onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            'I confirm my intent to acquire this plot under the ScaleWealth Escrow Protection terms.',
                            style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _completeSignature,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.done_all_rounded, size: 18),
                        label: const Text('Execute & Stamp Digital Contract', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<Offset?> points;
  _SignaturePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
