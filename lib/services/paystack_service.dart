import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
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
class PaystackService {
  /// Public key used for client-side transaction modal initialization.
  static String get publicKey {
    final key = dotenv.env['PAYSTACK_PUBLIC_KEY'] ?? '';
    if (key.isNotEmpty) return key;
    return 'pk_live_05c3f6c24b453816614c11e1a3d61e3c6842e8eb';
  }

  /// Secret key used for secure server-side transfers and bank verification.
  static String get secretKey {
    final key = dotenv.env['PAYSTACK_SECRET_KEY'] ?? '';
    if (key.isNotEmpty) return key;
    return 'sk_live_90573e6d729a2314f34dc674f9fa6554a1b23ce3';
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

  /// Fetches bank list from Paystack API (with fallback to defaultBanks)
  static Future<List<BankInfo>> getBankList() async {
    if (secretKey.isEmpty) return defaultBanks;
    try {
      final response = await http.get(
        Uri.parse('https://api.paystack.co/bank?country=nigeria&perPage=100'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == true && decoded['data'] is List) {
          final List rawList = decoded['data'];
          final parsed = rawList.map((item) => BankInfo.fromJson(Map<String, dynamic>.from(item))).toList();
          parsed.sort((a, b) => a.name.compareTo(b.name));
          return parsed.isNotEmpty ? parsed : defaultBanks;
        }
      }
      return defaultBanks;
    } catch (e) {
      debugPrint('Error fetching banks from Paystack: $e');
      return defaultBanks;
    }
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

    if (secretKey.isEmpty) {
      return {
        'success': true,
        'accountName': 'Verified Account Holder (Test)',
        'accountNumber': cleanAccount,
        'simulated': true,
      };
    }

    try {
      final url = Uri.parse('https://api.paystack.co/bank/resolve?account_number=$cleanAccount&bank_code=$bankCode');
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded['status'] == true) {
        final data = decoded['data'];
        return {
          'success': true,
          'accountName': data['account_name'] as String? ?? 'Verified Account',
          'accountNumber': data['account_number'] as String? ?? cleanAccount,
        };
      } else {
        return {
          'success': false,
          'message': decoded['message'] as String? ?? 'Could not resolve account name. Please check the account number.',
        };
      }
    } catch (e) {
      debugPrint('Paystack resolve error: $e');
      return {
        'success': false,
        'message': 'Network error verifying account details.',
      };
    }
  }

  /// Creates a Paystack transfer recipient for automated payouts.
  static Future<Map<String, dynamic>> createTransferRecipient({
    required String name,
    required String accountNumber,
    required String bankCode,
  }) async {
    if (secretKey.isEmpty) {
      return {
        'success': true,
        'recipientCode': 'RCP_mock_${DateTime.now().millisecondsSinceEpoch}',
        'simulated': true,
      };
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/transferrecipient'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'type': 'nuban',
          'name': name,
          'account_number': accountNumber.trim(),
          'bank_code': bankCode.trim(),
          'currency': 'NGN',
        }),
      );

      final decoded = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && decoded['status'] == true) {
        return {
          'success': true,
          'recipientCode': decoded['data']['recipient_code'] as String,
        };
      } else {
        return {
          'success': false,
          'message': decoded['message'] as String? ?? 'Failed to create transfer recipient.',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Initiates an instant direct bank transfer payout to a recipient.
  static Future<Map<String, dynamic>> initiateTransfer({
    required String recipientCode,
    required double amountInNaira,
    required String reason,
  }) async {
    final amountInKobo = (amountInNaira * 100).toInt();

    if (secretKey.isEmpty) {
      return {
        'success': true,
        'transferCode': 'TRF_mock_${DateTime.now().millisecondsSinceEpoch}',
        'reference': 'REF_mock_${DateTime.now().millisecondsSinceEpoch}',
        'simulated': true,
      };
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/transfer'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'source': 'balance',
          'amount': amountInKobo,
          'recipient': recipientCode,
          'reason': reason,
        }),
      );

      final decoded = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && decoded['status'] == true) {
        final data = decoded['data'];
        return {
          'success': true,
          'transferCode': data['transfer_code'] as String? ?? '',
          'reference': data['reference'] as String? ?? '',
          'status': data['status'] as String? ?? 'success',
        };
      } else {
        return {
          'success': false,
          'message': decoded['message'] as String? ?? 'Transfer request failed.',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error executing transfer: $e'};
    }
  }

  /// Initializes a subscription checkout transaction with Paystack API.
  static Future<Map<String, dynamic>> initializeTransaction({
    required String email,
    required double amountInNaira,
    required String planCode,
    required String callbackUrl,
  }) async {
    final amountInKobo = (amountInNaira * 100).toInt();

    // 1. Direct Paystack API call (Primary - No Edge Function dependency required)
    if (secretKey.isNotEmpty) {
      try {
        final bodyData = <String, dynamic>{
          'email': email.trim(),
          'amount': amountInKobo,
          'callback_url': callbackUrl,
        };
        // If a valid plan exists on Paystack, include it
        if (planCode.isNotEmpty && !planCode.startsWith('PLN_mock')) {
          bodyData['plan'] = planCode;
        }

        final response = await http.post(
          Uri.parse('https://api.paystack.co/transaction/initialize'),
          headers: {
            'Authorization': 'Bearer $secretKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(bodyData),
        );

        final decoded = jsonDecode(response.body);
        if ((response.statusCode == 200 || response.statusCode == 201) && decoded['status'] == true) {
          final data = decoded['data'];
          return {
            'success': true,
            'authorizationUrl': data['authorization_url'] as String?,
            'accessCode': data['access_code'] as String?,
            'reference': data['reference'] as String?,
          };
        } else {
          debugPrint('Paystack direct initialize with plan returned: ${response.body}');
          // If the custom plan code was rejected by Paystack, retry standard payment
          if (bodyData.containsKey('plan')) {
            bodyData.remove('plan');
            final retryResponse = await http.post(
              Uri.parse('https://api.paystack.co/transaction/initialize'),
              headers: {
                'Authorization': 'Bearer $secretKey',
                'Content-Type': 'application/json',
              },
              body: jsonEncode(bodyData),
            );
            final retryDecoded = jsonDecode(retryResponse.body);
            if ((retryResponse.statusCode == 200 || retryResponse.statusCode == 201) && retryDecoded['status'] == true) {
              final rData = retryDecoded['data'];
              return {
                'success': true,
                'authorizationUrl': rData['authorization_url'] as String?,
                'accessCode': rData['access_code'] as String?,
                'reference': rData['reference'] as String?,
              };
            }
          }
        }
      } catch (e) {
        debugPrint('Direct Paystack initialize error: $e');
      }
    }

    // 2. Secondary fallback via Supabase Edge Function (if deployed)
    try {
      final response = await SupabaseConfig.client.functions.invoke(
        'paystack',
        body: {
          'action': 'initialize',
          'email': email,
          'amountInNaira': amountInNaira,
          'planCode': planCode,
          'callbackUrl': callbackUrl,
        },
      );
      final data = response.data;
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
    } catch (e) {
      debugPrint('Paystack Edge function invoke error: $e');
    }

    return {
      'success': false,
      'message': 'Could not initialize Paystack payment. Please check your Paystack API keys.',
    };
  }

  /// Verifies transaction completion by transaction reference code.
  static Future<bool> verifyTransaction(String reference) async {
    // 1. Direct Paystack verification
    if (secretKey.isNotEmpty) {
      try {
        final response = await http.get(
          Uri.parse('https://api.paystack.co/transaction/verify/$reference'),
          headers: {
            'Authorization': 'Bearer $secretKey',
            'Content-Type': 'application/json',
          },
        );
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded['status'] == true && decoded['data']?['status'] == 'success') {
            return true;
          }
        }
      } catch (e) {
        debugPrint('Direct Paystack verify error: $e');
      }
    }

    // 2. Supabase function fallback
    try {
      final response = await SupabaseConfig.client.functions.invoke(
        'paystack',
        body: {
          'action': 'verify',
          'reference': reference,
        },
      );
      final data = response.data;
      if (data is Map) {
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('Paystack verification error: $e');
      return false;
    }
  }
}