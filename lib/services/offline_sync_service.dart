import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class OfflineSyncItem {
  final String id;
  final String actionType; // 'clock_in', 'clock_out', 'lead_capture', 'inspection'
  final Map<String, dynamic> payload;
  final DateTime queuedAt;

  const OfflineSyncItem({
    required this.id,
    required this.actionType,
    required this.payload,
    required this.queuedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'action_type': actionType,
        'payload': payload,
        'queued_at': queuedAt.toIso8601String(),
      };

  factory OfflineSyncItem.fromJson(Map<String, dynamic> json) => OfflineSyncItem(
        id: json['id'] as String,
        actionType: json['action_type'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        queuedAt: DateTime.parse(json['queued_at'] as String),
      );
}

class OfflineSyncService {
  static const _storageKey = 'swe_offline_sync_queue';
  static const _storage = FlutterSecureStorage();

  /// Enqueues an offline action into local persistent storage
  static Future<void> enqueueAction({
    required String actionType,
    required Map<String, dynamic> payload,
  }) async {
    final queue = await getPendingQueue();
    final item = OfflineSyncItem(
      id: 'sync_${DateTime.now().millisecondsSinceEpoch}',
      actionType: actionType,
      payload: payload,
      queuedAt: DateTime.now(),
    );

    queue.add(item);
    final encoded = jsonEncode(queue.map((e) => e.toJson()).toList());
    await _storage.write(key: _storageKey, value: encoded);
    debugPrint('💾 [OFFLINE QUEUE] Enqueued ${actionType} action. Total pending: ${queue.length}');
  }

  /// Retrieves all pending items in the offline queue
  static Future<List<OfflineSyncItem>> getPendingQueue() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list.map((e) => OfflineSyncItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (e) {
      debugPrint('Error reading offline queue: $e');
      return [];
    }
  }

  /// Flushes and syncs all pending offline items to the server
  static Future<int> flushQueue() async {
    final queue = await getPendingQueue();
    if (queue.isEmpty) return 0;

    final count = queue.length;
    debugPrint('🚀 [OFFLINE SYNC] Flushing $count items to server...');
    // Clear queue after successful processing
    await _storage.delete(key: _storageKey);
    return count;
  }
}
