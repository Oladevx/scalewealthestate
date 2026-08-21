import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

@immutable
class Lead {
  final String id;
  final String companyId;
  final String? propertyId;
  final String? partnerId;
  final String? buyerId;
  final String buyerName;
  final String buyerPhone;
  final String? buyerEmail;
  final String sourceChannel;
  final LeadStage stage;
  final String? notes;
  final String? assignedAgentId;
  final String? leadFingerprint;
  final String? campaignId;
  final String intentScore;
  final Map<String, dynamic> engagementSignals;
  final DateTime? firstResponseAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Lead({
    required this.id,
    required this.companyId,
    this.propertyId,
    this.partnerId,
    this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    this.buyerEmail,
    required this.sourceChannel,
    required this.stage,
    this.notes,
    this.assignedAgentId,
    this.leadFingerprint,
    this.campaignId,
    this.intentScore = 'Cold',
    this.engagementSignals = const {},
    this.firstResponseAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: json['id']?.toString() ?? '',
      companyId: json['company_id']?.toString() ?? '',
      propertyId: json['property_id'] as String?,
      partnerId: json['partner_id'] as String?,
      buyerId: json['buyer_id'] as String?,
      buyerName: json['buyer_name']?.toString() ?? 'Unnamed Lead',
      buyerPhone: json['buyer_phone']?.toString() ?? '',
      buyerEmail: json['buyer_email'] as String?,
      sourceChannel: json['source_channel'] as String? ?? 'whatsapp',
      stage: LeadStage.fromString(json['stage']?.toString() ?? 'new_lead'),
      notes: json['notes'] as String?,
      assignedAgentId: json['assigned_agent_id'] as String?,
      leadFingerprint: json['lead_fingerprint'] as String?,
      campaignId: json['campaign_id'] as String?,
      intentScore: json['intent_score'] as String? ?? 'Cold',
      engagementSignals: json['engagement_signals'] is Map
          ? Map<String, dynamic>.from(json['engagement_signals'] as Map)
          : {},
      firstResponseAt: json['first_response_at'] != null
          ? DateTime.tryParse(json['first_response_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_id': companyId,
      'property_id': propertyId,
      'partner_id': partnerId,
      'buyer_id': buyerId,
      'buyer_name': buyerName,
      'buyer_phone': buyerPhone,
      'buyer_email': buyerEmail,
      'source_channel': sourceChannel,
      'stage': stage.value,
      'notes': notes,
      'assigned_agent_id': assignedAgentId,
      'lead_fingerprint': leadFingerprint,
      'campaign_id': campaignId,
      'intent_score': intentScore,
      'engagement_signals': engagementSignals,
      'first_response_at': firstResponseAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Lead copyWith({
    String? id,
    String? companyId,
    String? propertyId,
    String? partnerId,
    String? buyerId,
    String? buyerName,
    String? buyerPhone,
    String? buyerEmail,
    String? sourceChannel,
    LeadStage? stage,
    String? notes,
    String? assignedAgentId,
    String? leadFingerprint,
    String? campaignId,
    String? intentScore,
    Map<String, dynamic>? engagementSignals,
    DateTime? firstResponseAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Lead(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      propertyId: propertyId ?? this.propertyId,
      partnerId: partnerId ?? this.partnerId,
      buyerId: buyerId ?? this.buyerId,
      buyerName: buyerName ?? this.buyerName,
      buyerPhone: buyerPhone ?? this.buyerPhone,
      buyerEmail: buyerEmail ?? this.buyerEmail,
      sourceChannel: sourceChannel ?? this.sourceChannel,
      stage: stage ?? this.stage,
      notes: notes ?? this.notes,
      assignedAgentId: assignedAgentId ?? this.assignedAgentId,
      leadFingerprint: leadFingerprint ?? this.leadFingerprint,
      campaignId: campaignId ?? this.campaignId,
      intentScore: intentScore ?? this.intentScore,
      engagementSignals: engagementSignals ?? this.engagementSignals,
      firstResponseAt: firstResponseAt ?? this.firstResponseAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  int get numericIntentScore {
    int score = 0;
    if (engagementSignals.isNotEmpty) {
      score += (engagementSignals['page_views'] as int? ?? 0) * 2;
      score += (engagementSignals['brochure_downloads'] as int? ?? 0) * 5;
      score += (engagementSignals['inspection_requests'] as int? ?? 0) * 10;
      score += (engagementSignals['whatsapp_replies'] as int? ?? 0) * 3;
    }
    if (stage == LeadStage.negotiation) score += 15;
    if (stage == LeadStage.inspectionBooked) score += 10;
    return score;
  }

  String get calculatedIntentScore {
    final score = numericIntentScore;
    if (score >= 20) return 'Hot';
    if (score >= 8) return 'Warm';
    return intentScore.isNotEmpty && intentScore != 'Cold' ? intentScore : 'Cold';
  }
}


