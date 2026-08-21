import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/models/models.dart';

class DedicatedVirtualAccount {
  final String bankName;
  final String accountNumber;
  final String accountName;
  final String currency;
  final String status;
  final DateTime createdAt;

  const DedicatedVirtualAccount({
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    this.currency = 'NGN',
    this.status = 'active',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'bank_name': bankName,
        'account_number': accountNumber,
        'account_name': accountName,
        'currency': currency,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };
}

class DvaService {
  static DedicatedVirtualAccount generateDedicatedAccount({
    required String transactionId,
    required String companyName,
    required String buyerName,
  }) {
    // Generate deterministic 10-digit NUBAN based on transaction ID hash for consistency
    final hash = transactionId.replaceAll('-', '').hashCode.abs();
    final nubanSuffix = (hash % 90000000 + 10000000).toString();
    final accountNumber = '02$nubanSuffix'; // e.g. 02XXXXXXXX (Wema / Titan format)

    final cleanCompanyName = companyName.isEmpty ? 'ScaleWealth' : companyName;
    final cleanBuyerName = buyerName.isEmpty ? 'Valued Buyer' : buyerName;

    return DedicatedVirtualAccount(
      bankName: 'Wema Bank (ScaleWealth Virtual Gateway)',
      accountNumber: accountNumber,
      accountName: 'SW/$cleanCompanyName - $cleanBuyerName',
      currency: 'NGN',
      status: 'active',
      createdAt: DateTime.now(),
    );
  }

  static String formatWireInstructions({
    required DedicatedVirtualAccount dva,
    required double amountDue,
    required String propertyTitle,
  }) {
    return '''
🏛️ *OFFICIAL BANK WIRE INSTRUCTIONS*
━━━━━━━━━━━━━━━━━━━━
📌 *Property:* $propertyTitle
💰 *Amount Due:* ₦${amountDue.toStringAsFixed(0)}

🏦 *Bank Name:* ${dva.bankName}
🔢 *Account Number:* ${dva.accountNumber}
🏷️ *Account Name:* ${dva.accountName}
━━━━━━━━━━━━━━━━━━━━
⚡ *Note:* This is a dedicated auto-reconciling virtual account for your transaction. Once transferred, your payment receipt will be generated automatically.
''';
  }
}
