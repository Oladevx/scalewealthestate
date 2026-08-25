import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:scalewealthestate/config/supabase_config.dart';

/// Bank data model for Nigerian Financial Institutions
class BankInfo {
  final String name;
  final String code;
  final String? slug;

  const BankInfo({
    required this.name,
    required this.code,
    this.slug,
  });

  factory BankInfo.fromJson(Map<String, dynamic> json) {
    return BankInfo(
      name: json['name'] as String? ?? '',
      code: json['code'] as String? ?? '',
      slug: json['slug'] as String?,
    );
  }
}

/// Service handling Paystack subscription payments, bank account verification,
/// and automated commission transfers.
///
/// SECURITY: the Paystack SECRET key never lives in the client. Every
/// secret-key operation is proxied through the `paystack` Supabase Edge
/// Function, which injects PAYSTACK_SECRET_KEY server-side.
class PaystackService {
  /// Public key used for client-side transaction modal initialization.
  /// Public keys are safe to embed in clients by design.
  static String get publicKey {
    final key = dotenv.env['PAYSTACK_PUBLIC_KEY'] ?? '';
    if (key.isNotEmpty) return key;
    return 'pk_live_05c3f6c24b453816614c11e1a3d61e3c6842e8eb';
  }

  /// Default curated list of Nigerian commercial banks and prominent FinTechs
  static const List<BankInfo> defaultBanks = [
    BankInfo(name: 'Access Bank', code: '044'),
    BankInfo(name: 'Guaranty Trust Bank (GTBank)', code: '058'),
    BankInfo(name: 'Zenith Bank', code: '057'),
    BankInfo(name: 'First Bank of Nigeria', code: '011'),
    BankInfo(name: 'United Bank for Africa (UBA)', code: '033'),
    BankInfo(name: 'OPay Digital Services', code: '999992'),
    BankInfo(name: 'PalmPay', code: '999991'),
    BankInfo(name: 'Kuda Microfinance Bank', code: '50211'),
    BankInfo(name: 'Moniepoint Microfinance Bank', code: '50515'),
    BankInfo(name: 'Stanbic IBTC Bank', code: '221'),
    BankInfo(name: 'Fidelity Bank', code: '070'),
    BankInfo(name: 'First City Monument Bank (FCMB)', code: '214'),
    BankInfo(name: 'Sterling Bank', code: '232'),
    BankInfo(name: 'Union Bank of Nigeria', code: '032'),
    BankInfo(name: 'Wema Bank (ALAT)', code: '035'),
    BankInfo(name: 'Ecobank Nigeria', code: '050'),
    BankInfo(name: 'Polaris Bank', code: '076'),
    BankInfo(name: 'Keystone Bank', code: '082'),
    BankInfo(name: 'Providus Bank', code: '101'),
    BankInfo(name: 'Taj Bank', code: '302'),
    BankInfo(name: 'Jaiz Bank', code: '301'),
    BankInfo(name: 'VFD Microfinance Bank', code: '566'),
    BankInfo(name: 'FairMoney Microfinance Bank', code: '51318'),
    BankInfo(name: 'Rubies MFB', code: '125'),
  ];

  static Future<Map<dynamic, dynamic>?> _invoke(Map<String, dynamic> body) async {
    try {
      final response = await SupabaseConfig.client.functions.invoke('paystack', body: body);
      final data = response.data;
      if (data is Map) return data;
      return null;
    } catch (e) {
      debugPrint('Paystack edge function error (${body['action']}): $e');
      return null;
    }
  }

  /// Fetches bank list from Paystack API (with fallback to defaultBanks)
  static Future<List<BankInfo>> getBankList() async {
    final data = await _invoke({'action': 'banks'});
    if (data != null && data['success'] == true && data['banks'] is List) {
      final List rawList = data['banks'] as List;
      final parsed = rawList
          .map((item) => BankInfo.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      if (parsed.isNotEmpty) {
        parsed.sort((a, b) => a.name.compareTo(b.name));
        return parsed;
      }
    }
    return defaultBanks;
  }

  /// Resolves an account number against a specific bank to verify the account owner.
  static Future<Map<String, dynamic>> resolveAccountNumber({
    required String accountNumber,
    required String bankCode,
  }) async {
    final cleanAccount = accountNumber.replaceAll(RegExp(r'\D'), '').trim();
    if (cleanAccount.length != 10) {
      return {'success': false, 'message': 'Account number must be exactly 10 digits.'};
    }

    final data = await _invoke({
      'action': 'resolve_account',
      'accountNumber': cleanAccount,
      'bankCode': bankCode.trim(),
    });
    if (data != null && data['success'] == true) {
      return {
        'success': true,
        'accountName': data['accountName'] as String? ?? 'Verified Account',
        'accountNumber': data['accountNumber'] as String? ?? cleanAccount,
      };
    }
    return {
      'success': false,
      'message': data?['message'] as String? ?? 'Could not resolve account name. Please check the account number.',
    };
  }

  /// Creates a Paystack transfer recipient for automated payouts.
  static Future<Map<String, dynamic>> createTransferRecipient({
    required String name,
    required String accountNumber,
    required String bankCode,
  }) async {
    final data = await _invoke({
      'action': 'create_recipient',
      'name': name,
      'accountNumber': accountNumber.trim(),
      'bankCode': bankCode.trim(),
    });
    if (data != null && data['success'] == true) {
      return {
        'success': true,
        'recipientCode': data['recipientCode'] as String? ?? '',
      };
    }
    return {
      'success': false,
      'message': data?['message'] as String? ?? 'Failed to create transfer recipient.',
    };
  }

  /// Initiates an instant direct bank transfer payout to a recipient.
  static Future<Map<String, dynamic>> initiateTransfer({
    required String recipientCode,
    required double amountInNaira,
    required String reason,
  }) async {
    final data = await _invoke({
      'action': 'transfer',
      'recipientCode': recipientCode,
      'amountInNaira': amountInNaira,
      'reason': reason,
    });
    if (data != null && data['success'] == true) {
      return {
        'success': true,
        'transferCode': data['transferCode'] as String? ?? '',
        'reference': data['reference'] as String? ?? '',
        'status': data['status'] as String? ?? 'success',
      };
    }
    return {
      'success': false,
      'message': data?['message'] as String? ?? 'Transfer request failed.',
    };
  }

  /// Initializes a subscription checkout transaction via the Supabase Edge Function.
  static Future<Map<String, dynamic>> initializeTransaction({
    required String email,
    required double amountInNaira,
    required String planCode,
    required String callbackUrl,
  }) async {
    final data = await _invoke({
      'action': 'initialize',
      'email': email,
      'amountInNaira': amountInNaira,
      'planCode': planCode,
      'callbackUrl': callbackUrl,
    });
    if (data != null && data['success'] == true) {
      return {
        'success': true,
        'authorizationUrl': data['authorizationUrl'] as String?,
        'accessCode': data['accessCode'] as String?,
        'reference': data['reference'] as String?,
      };
    }
    return {
      'success': false,
      'message': data?['message'] as String? ??
          'Could not initialize Paystack payment. Please try again shortly.',
    };
  }

  /// Verifies transaction completion by transaction reference code.
  static Future<bool> verifyTransaction(String reference) async {
    final data = await _invoke({
      'action': 'verify',
      'reference': reference,
    });
    return data?['success'] == true;
  }
}
