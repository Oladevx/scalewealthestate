import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  NotificationService();

  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification clicked with payload: ${response.payload}');
      },
    );

    _isInitialized = true;
  }

  Future<String?> getFcmToken() async {
    return 'fcm-device-token-default';
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'scalewealth_channel',
      'ScaleWealth Notifications',
      channelDescription: 'Real estate notifications and updates',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(id, title, body, details, payload: payload);
  }

  /// Displays SLA Breach warning notification
  Future<void> showLeadSlaWarning({
    required String leadName,
    required int hoursRemaining,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '🚨 Lead SLA Warning',
      body: 'Lead "$leadName" requires attention within $hoursRemaining hours to avoid SLA breach.',
    );
  }

  /// Displays Commission status update notification
  Future<void> showCommissionStatusChange({
    required String partnerName,
    required double amount,
    required String status,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '💰 Commission Update',
      body: 'Payout of ₦${amount.toStringAsFixed(0)} for $partnerName status changed to ${status.toUpperCase()}.',
    );
  }

  /// Schedules inspection reminder 1 hour prior to site visit
  Future<void> scheduleInspectionReminder({
    required String inspectionId,
    required String propertyTitle,
    required DateTime scheduledTime,
  }) async {
    final reminderTime = scheduledTime.subtract(const Duration(hours: 1));
    if (reminderTime.isBefore(DateTime.now())) {
      await showNotification(
        id: inspectionId.hashCode,
        title: '🗓 Upcoming Inspection',
        body: 'Inspection for "$propertyTitle" starts in less than an hour.',
      );
      return;
    }

    await showNotification(
      id: inspectionId.hashCode,
      title: '🗓 Inspection Reminder',
      body: 'Reminder: Inspection for "$propertyTitle" is scheduled in 1 hour.',
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
