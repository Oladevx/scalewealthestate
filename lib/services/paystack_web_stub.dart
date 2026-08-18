import 'dart:async';

Future<Map<String, dynamic>> openPaystackPopup({
  required String publicKey,
  required String email,
  required int amountInKobo,
  required String reference,
  String? planName,
  String? planCode,
}) async {
  return {
    'success': false,
    'message': 'Paystack popup is only supported on web browsers.',
  };
}
