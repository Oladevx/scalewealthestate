import 'dart:async';
import 'dart:js_interop';

@JS('paystackPopCheckout')
external void _paystackPopCheckout(
  JSAny config,
  JSFunction onSuccess,
  JSFunction onCancel,
);

Future<Map<String, dynamic>> openPaystackPopup({
  required String publicKey,
  required String email,
  required int amountInKobo,
  required String reference,
  String? planCode,
}) {
  final completer = Completer<Map<String, dynamic>>();

  try {
    final config = {
      'key': publicKey,
      'email': email,
      'amount': amountInKobo,
      'ref': reference,
      'plan': (planCode != null && planCode.isNotEmpty && !planCode.startsWith('PLN_mock')) ? planCode : null,
    }.jsify();

    final onSuccess = ((JSAny? ref) {
      if (!completer.isCompleted) {
        completer.complete({
          'success': true,
          'reference': ref?.dartify()?.toString() ?? reference,
        });
      }
    }).toJS;

    final onCancel = (() {
      if (!completer.isCompleted) {
        completer.complete({
          'success': false,
          'cancelled': true,
          'message': 'Payment modal was closed.',
        });
      }
    }).toJS;

    _paystackPopCheckout(config!, onSuccess, onCancel);
  } catch (e) {
    if (!completer.isCompleted) {
      completer.complete({
        'success': false,
        'message': 'Could not initialize Paystack popup: $e',
      });
    }
  }

  return completer.future;
}
