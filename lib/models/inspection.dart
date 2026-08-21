import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

@immutable
class Inspection {
  final String id;
  final String companyId;
  final String? propertyId;
  final String? leadId;
  final String? buyerId;
  final String? partnerId;
  final String scheduledDate;
  final String scheduledTime;
  final InspectionStatus status;
  final String? notes;
  final DateTime createdAt;

  const Inspection({
    required this.id,
    required this.companyId,
    this.propertyId,
    this.leadId,
    this.buyerId,
    this.partnerId,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  String? get assignedAgentId => partnerId;

  DateTime get scheduledAt {
    try {
      final date = DateTime.parse(scheduledDate);
      if (scheduledTime.contains(':')) {
        final parts = scheduledTime.split(':');
        final hour = int.parse(parts[0].trim());
        final minute = int.parse(parts[1].trim().split(' ').first);
        return DateTime(date.year, date.month, date.day, hour, minute);
      }
      return date;
    } catch (_) {
      return createdAt;
    }
  }

  factory Inspection.fromJson(Map<String, dynamic> json) {
    return Inspection(
      id: json['id']?.toString() ?? '',
      companyId: json['company_id']?.toString() ?? '',
      propertyId: json['property_id'] as String?,
      leadId: json['lead_id'] as String?,
      buyerId: json['buyer_id'] as String?,
      partnerId: json['partner_id'] as String?,
      scheduledDate: json['scheduled_date']?.toString() ?? '',
      scheduledTime: json['scheduled_time']?.toString() ?? '',
      status: InspectionStatus.fromString(json['status']?.toString() ?? 'scheduled'),
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_id': companyId,
      'property_id': propertyId,
      'lead_id': leadId,
      'buyer_id': buyerId,
      'partner_id': partnerId,
      'scheduled_date': scheduledDate,
      'scheduled_time': scheduledTime,
      'status': status.value,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Inspection copyWith({
    String? id,
    String? companyId,
    String? propertyId,
    String? leadId,
    String? buyerId,
    String? partnerId,
    String? scheduledDate,
    String? scheduledTime,
    InspectionStatus? status,
    String? notes,
    DateTime? createdAt,
  }) {
    return Inspection(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      propertyId: propertyId ?? this.propertyId,
      leadId: leadId ?? this.leadId,
      buyerId: buyerId ?? this.buyerId,
      partnerId: partnerId ?? this.partnerId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
