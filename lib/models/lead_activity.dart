import 'package:flutter/foundation.dart';

@immutable
class LeadActivity {
  final String id;
  final String leadId;
  final String activityType; // 'call', 'whatsapp', 'email', 'note', 'stage_change', 'inspection', 'document'
  final String description;
  final String? performedBy;
  final DateTime createdAt;

  const LeadActivity({
    required this.id,
    required this.leadId,
    required this.activityType,
    required this.description,
    this.performedBy,
    required this.createdAt,
  });

  factory LeadActivity.fromJson(Map<String, dynamic> json) {
    return LeadActivity(
      id: json['id'] as String,
      leadId: json['lead_id'] as String,
      activityType: json['activity_type'] as String,
      description: json['description'] as String,
      performedBy: json['performed_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lead_id': leadId,
      'activity_type': activityType,
      'description': description,
      'performed_by': performedBy,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
