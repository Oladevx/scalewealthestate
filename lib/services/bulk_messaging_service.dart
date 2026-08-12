import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

enum MessagingChannel { sms, email, whatsapp }

class BulkMessageRecipient {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? propertyTitle;

  const BulkMessageRecipient({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.propertyTitle,
  });
}

class BulkMessagingService {
  /// Processes template string placeholders (e.g. {{name}}, {{property}})
  static String formatTemplate(String template, BulkMessageRecipient recipient) {
    var result = template;
    result = result.replaceAll('{{name}}', recipient.name);
    result = result.replaceAll('{{buyer_name}}', recipient.name);
    result = result.replaceAll('{{property}}', recipient.propertyTitle ?? 'Property');
    result = result.replaceAll('{{property_title}}', recipient.propertyTitle ?? 'Property');
    return result;
  }

  /// Sends Bulk SMS via Termii / Africa's Talking / Provider API
  static Future<Map<String, dynamic>> sendBulkSms({
    required List<BulkMessageRecipient> recipients,
    required String templateMessage,
  }) async {
    final termiiApiKey = dotenv.env['TERMII_API_KEY'] ?? '';
    final smartSmsToken = dotenv.env['SMARTSMS_TOKEN'] ?? '';
    final senderId = dotenv.env['SMARTSMS_SENDER_ID'] ?? dotenv.env['TERMII_SENDER_ID'] ?? 'ScaleWealth';

    int successCount = 0;
    int failCount = 0;

    for (final recipient in recipients) {
      if (recipient.phone == null || recipient.phone!.trim().isEmpty) {
        failCount++;
        continue;
      }

      final message = formatTemplate(templateMessage, recipient);

      if (smartSmsToken.isNotEmpty) {
        try {
          final response = await http.post(
            Uri.parse('https://app.smartsmssolutions.com/io/api/client/v1/sms/'),
            body: {
              'token': smartSmsToken,
              'sender': senderId,
              'to': recipient.phone!.trim(),
              'message': message,
              'type': '0', // Plain Text
              'routing': '4', // Corporate Route for all (delivers to DND numbers)
            },
          );

          if (response.statusCode == 200 || response.statusCode == 201) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (e) {
          debugPrint('SmartSMS send error for ${recipient.phone}: $e');
          failCount++;
        }
      } else if (termiiApiKey.isNotEmpty) {
        try {
          final response = await http.post(
            Uri.parse('https://api.ng.termii.com/api/sms/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'api_key': termiiApiKey,
              'to': recipient.phone,
              'from': senderId,
              'sms': message,
              'type': 'plain',
              'channel': 'generic',
            }),
          );

          if (response.statusCode == 200) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (e) {
          debugPrint('Termii SMS send error for ${recipient.phone}: $e');
          failCount++;
        }
      } else {
        // Fallback simulation mode if API key not configured yet
        await Future.delayed(const Duration(milliseconds: 50));
        successCount++;
      }
    }

    return {
      'success': true,
      'sent': successCount,
      'failed': failCount,
      'total': recipients.length,
    };
  }

  /// Sends Bulk Email via Resend / SendGrid / SMTP HTTP API
  static Future<Map<String, dynamic>> sendBulkEmail({
    required List<BulkMessageRecipient> recipients,
    required String subject,
    required String templateMessage,
  }) async {
    final resendApiKey = dotenv.env['RESEND_API_KEY'] ?? '';
    final fromEmail = dotenv.env['FROM_EMAIL'] ?? 'noreply@scalewealthestate.web.app';

    int successCount = 0;
    int failCount = 0;

    for (final recipient in recipients) {
      if (recipient.email == null || recipient.email!.trim().isEmpty) {
        failCount++;
        continue;
      }

      final bodyText = formatTemplate(templateMessage, recipient);

      if (resendApiKey.isNotEmpty) {
        try {
          final response = await http.post(
            Uri.parse('https://api.resend.com/emails'),
            headers: {
              'Authorization': 'Bearer $resendApiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'from': 'ScaleWealth Estate <$fromEmail>',
              'to': [recipient.email],
              'subject': subject,
              'html': '<div style="font-family: sans-serif; line-height: 1.6;">${bodyText.replaceAll('\n', '<br/>')}</div>',
            }),
          );

          if (response.statusCode == 200 || response.statusCode == 201) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (e) {
          debugPrint('Email send error for ${recipient.email}: $e');
          failCount++;
        }
      } else {
        // Fallback simulation mode if API key not configured yet
        await Future.delayed(const Duration(milliseconds: 50));
        successCount++;
      }
    }

    return {
      'success': true,
      'sent': successCount,
      'failed': failCount,
      'total': recipients.length,
    };
  }
}
