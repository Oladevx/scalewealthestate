import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class EscrowSplitResult {
  final double totalAmount;
  final double developerAmount;
  final double realtorAmount;
  final double platformAmount;
  final double developerRate;
  final double realtorRate;
  final double platformRate;

  const EscrowSplitResult({
    required this.totalAmount,
    required this.developerAmount,
    required this.realtorAmount,
    required this.platformAmount,
    this.developerRate = 0.85,
    this.realtorRate = 0.10,
    this.platformRate = 0.05,
  });

  String get formattedTotal => '₦${NumberFormat('#,##0.00').format(totalAmount)}';
  String get formattedDeveloper => '₦${NumberFormat('#,##0.00').format(developerAmount)} (85%)';
  String get formattedRealtor => '₦${NumberFormat('#,##0.00').format(realtorAmount)} (10%)';
  String get formattedPlatform => '₦${NumberFormat('#,##0.00').format(platformAmount)} (5%)';
}

class EscrowService {
  static const double defaultDeveloperRate = 0.85; // 85% Developer Payout
  static const double defaultRealtorRate = 0.10;   // 10% Realtor Direct Commission
  static const double defaultPlatformRate = 0.05;  // 5% ScaleWealth Platform Fee

  /// Computes the 85 / 10 / 5 split on any real estate gross payment.
  static EscrowSplitResult calculateSplit({
    required double totalAmount,
    double developerRate = defaultDeveloperRate,
    double realtorRate = defaultRealtorRate,
    double platformRate = defaultPlatformRate,
  }) {
    final developerAmount = totalAmount * developerRate;
    final realtorAmount = totalAmount * realtorRate;
    final platformAmount = totalAmount * platformRate;

    return EscrowSplitResult(
      totalAmount: totalAmount,
      developerAmount: developerAmount,
      realtorAmount: realtorAmount,
      platformAmount: platformAmount,
      developerRate: developerRate,
      realtorRate: realtorRate,
      platformRate: platformRate,
    );
  }

  /// Simulates / processes webhook settlement from Monnify / Providus / Paystack
  static Future<Map<String, dynamic>> processWebhookSettlement({
    required String transactionId,
    required String reference,
    required double amount,
    required String bankName,
  }) async {
    final split = calculateSplit(totalAmount: amount);

    debugPrint('⚡ [ESCROW WEBHOOK] Payment verified for Ref: $reference');
    debugPrint('-> 🏢 Developer Disbursed: ${split.formattedDeveloper}');
    debugPrint('-> 👤 Realtor Credited: ${split.formattedRealtor}');
    debugPrint('-> 🛡️ Platform Fee: ${split.formattedPlatform}');

    return {
      'status': 'settled',
      'reference': reference,
      'settled_at': DateTime.now().toIso8601String(),
      'split': {
        'total': split.totalAmount,
        'developer': split.developerAmount,
        'realtor': split.realtorAmount,
        'platform': split.platformAmount,
      }
    };
  }
}
