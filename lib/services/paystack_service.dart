import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:scalewealthestate/config/supabase_config.dart';

/// Service handling Paystack subscription payments and transaction verifications.
///
/// All operations that require the Paystack secret key are proxied through the
/// Supabase edge function `paystack` so the secret never ships with the client.
class PaystackService {
  /// Public key used for client-side transaction modal initialization.
  /// Safe for web bundle exposure. Must come from env for non-web builds.
  static String get publicKey => dotenv.env['PAYSTACK_PUBLIC_KEY'] ?? '';

  /// Initializes a subscription checkout transaction with Paystack API.
  ///
  /// Returns a map containing:
  /// - `success`: bool
  /// - `authorizationUrl`: String (Paystack payment portal URL)
  /// - `reference`: String (Unique Paystack transaction reference)
  static Future<Map<String, dynamic>> initializeTransaction({
    required String email,
    required double amountInNaira,
    required String planCode,
    required String callbackUrl,
  }) async {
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
      return {
        'success': false,
        'message': 'Unexpected response from payment server.',
      };
    } catch (e) {
      debugPrint('Paystack initialization error: $e');
      return {
        'success': false,
        'message': 'Network error initializing Paystack: $e',
      };
    }
  }

  /// Verifies transaction completion by transaction reference code.
  static Future<bool> verifyTransaction(String reference) async {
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