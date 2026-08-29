import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum MandateType {
  directLandlord('Direct Landlord', 'Exclusive direct mandate with owner', Colors.green),
  caretakerMandate('Caretaker Mandate', 'Direct caretaker representation', Colors.blue),
  coBroker('Co-Broker', 'Shared brokerage with lead agent', Colors.orange);

  final String label;
  final String description;
  final Color badgeColor;
  const MandateType(this.label, this.description, this.badgeColor);

  static MandateType fromString(String? val) {
    if (val == 'caretaker_mandate') return MandateType.caretakerMandate;
    if (val == 'co_broker') return MandateType.coBroker;
    return MandateType.directLandlord;
  }

  String get dbValue {
    switch (this) {
      case MandateType.directLandlord:
        return 'direct_landlord';
      case MandateType.caretakerMandate:
        return 'caretaker_mandate';
      case MandateType.coBroker:
        return 'co_broker';
    }
  }
}

class HouseRequest {
  final String id;
  final String companyId;
  final String? userId;
  final String seekerName;
  final String seekerPhone;
  final String? seekerEmail;
  final String purpose; // 'rent', 'buy', 'shortlet'
  final String propertyType; // 'self_contain', 'mini_flat_1bed', 'flat_2bed', 'flat_3bed', etc.
  final List<String> targetLocations;
  final double budgetMin;
  final double budgetMax;
  final List<String> mustHaveAmenities;
  final String moveInTimeline; // 'immediate', 'within_14_days', 'within_30_days', etc.
  final String? additionalNotes;
  final String status; // 'open', 'matched', 'viewing_scheduled', 'closed'
  final DateTime createdAt;
  final List<HouseMatch> matches;

  const HouseRequest({
    required this.id,
    required this.companyId,
    this.userId,
    required this.seekerName,
    required this.seekerPhone,
    this.seekerEmail,
    this.purpose = 'rent',
    required this.propertyType,
    required this.targetLocations,
    required this.budgetMin,
    required this.budgetMax,
    this.mustHaveAmenities = const [],
    this.moveInTimeline = 'within_30_days',
    this.additionalNotes,
    this.status = 'open',
    required this.createdAt,
    this.matches = const [],
  });

  String get formattedBudgetRange {
    final cur = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0);
    if (budgetMin > 0) {
      return '${cur.format(budgetMin)} - ${cur.format(budgetMax)}/yr';
    }
    return 'Up to ${cur.format(budgetMax)}/yr';
  }

  String get propertyTypeLabel {
    switch (propertyType) {
      case 'self_contain':
        return 'Self-Contain Room';
      case 'mini_flat_1bed':
        return '1-Bedroom Mini Flat';
      case 'flat_2bed':
        return '2-Bedroom Flat';
      case 'flat_3bed':
        return '3-Bedroom Flat';
      case 'duplex_4bed':
        return '4-Bedroom Duplex';
      case 'commercial':
        return 'Commercial Space / Office';
      default:
        return propertyType.replaceAll('_', ' ').toUpperCase();
    }
  }

  String get moveInLabel {
    switch (moveInTimeline) {
      case 'immediate':
        return '🔥 Urgent (Immediate)';
      case 'within_14_days':
        return '⚡ Within 14 Days';
      case 'within_30_days':
        return '📅 Within 30 Days';
      default:
        return 'Exploring Options';
    }
  }

  factory HouseRequest.fromJson(Map<String, dynamic> json, {List<HouseMatch> matches = const []}) {
    return HouseRequest(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      userId: json['user_id'] as String?,
      seekerName: json['seeker_name'] as String? ?? 'House Seeker',
      seekerPhone: json['seeker_phone'] as String? ?? '',
      seekerEmail: json['seeker_email'] as String?,
      purpose: json['purpose'] as String? ?? 'rent',
      propertyType: json['property_type'] as String? ?? 'flat_2bed',
      targetLocations: (json['target_locations'] as List?)?.map((e) => e.toString()).toList() ?? [],
      budgetMin: (json['budget_min'] as num?)?.toDouble() ?? 0.0,
      budgetMax: (json['budget_max'] as num?)?.toDouble() ?? 0.0,
      mustHaveAmenities: (json['must_have_amenities'] as List?)?.map((e) => e.toString()).toList() ?? [],
      moveInTimeline: json['move_in_timeline'] as String? ?? 'within_30_days',
      additionalNotes: json['additional_notes'] as String?,
      status: json['status'] as String? ?? 'open',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : DateTime.now(),
      matches: matches,
    );
  }

  Map<String, dynamic> toJson() => {
        'company_id': companyId,
        'user_id': userId,
        'seeker_name': seekerName,
        'seeker_phone': seekerPhone,
        'seeker_email': seekerEmail,
        'purpose': purpose,
        'property_type': propertyType,
        'target_locations': targetLocations,
        'budget_min': budgetMin,
        'budget_max': budgetMax,
        'must_have_amenities': mustHaveAmenities,
        'move_in_timeline': moveInTimeline,
        'additional_notes': additionalNotes,
        'status': status,
      };
}

class HouseMatch {
  final String id;
  final String requestId;
  final String companyId;
  final String agentId;
  final String? agentName;
  final String? agentPhone;
  final String? propertyId;
  final String propertyTitle;
  final String propertyLocation;
  final double annualRent;
  final double legalFee;
  final double agencyFee;
  final double cautionDeposit;
  final double serviceCharge;
  final double totalPackage;
  final MandateType mandateType;
  final String? videoTourUrl;
  final List<String> photos;
  final List<String> amenitiesPresent;
  final String? agentPitch;
  final String status;
  final DateTime createdAt;

  const HouseMatch({
    required this.id,
    required this.requestId,
    required this.companyId,
    required this.agentId,
    this.agentName,
    this.agentPhone,
    this.propertyId,
    required this.propertyTitle,
    required this.propertyLocation,
    required this.annualRent,
    required this.legalFee,
    required this.agencyFee,
    required this.cautionDeposit,
    required this.serviceCharge,
    required this.totalPackage,
    required this.mandateType,
    this.videoTourUrl,
    this.photos = const [],
    this.amenitiesPresent = const [],
    this.agentPitch,
    this.status = 'pending',
    required this.createdAt,
  });

  String get formattedRent => '₦${NumberFormat('#,##0').format(annualRent)}/yr';
  String get formattedTotalPackage => '₦${NumberFormat('#,##0').format(totalPackage)} Total Package';

  factory HouseMatch.fromJson(Map<String, dynamic> json) {
    return HouseMatch(
      id: json['id'] as String,
      requestId: json['request_id'] as String,
      companyId: json['company_id'] as String,
      agentId: json['agent_id'] as String,
      agentName: json['agent_name'] as String?,
      agentPhone: json['agent_phone'] as String?,
      propertyId: json['property_id'] as String?,
      propertyTitle: json['property_title'] as String? ?? 'Verified Property',
      propertyLocation: json['property_location'] as String? ?? '',
      annualRent: (json['annual_rent'] as num?)?.toDouble() ?? 0.0,
      legalFee: (json['legal_fee'] as num?)?.toDouble() ?? 0.0,
      agencyFee: (json['agency_fee'] as num?)?.toDouble() ?? 0.0,
      cautionDeposit: (json['caution_deposit'] as num?)?.toDouble() ?? 0.0,
      serviceCharge: (json['service_charge'] as num?)?.toDouble() ?? 0.0,
      totalPackage: (json['total_package'] as num?)?.toDouble() ?? 0.0,
      mandateType: MandateType.fromString(json['mandate_type'] as String?),
      videoTourUrl: json['video_tour_url'] as String?,
      photos: (json['photos'] as List?)?.map((e) => e.toString()).toList() ?? [],
      amenitiesPresent: (json['amenities_present'] as List?)?.map((e) => e.toString()).toList() ?? [],
      agentPitch: json['agent_pitch'] as String?,
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'request_id': requestId,
        'company_id': companyId,
        'agent_id': agentId,
        'property_id': propertyId,
        'property_title': propertyTitle,
        'property_location': propertyLocation,
        'annual_rent': annualRent,
        'legal_fee': legalFee,
        'agency_fee': agencyFee,
        'caution_deposit': cautionDeposit,
        'service_charge': serviceCharge,
        'total_package': totalPackage,
        'mandate_type': mandateType.dbValue,
        'video_tour_url': videoTourUrl,
        'photos': photos,
        'amenities_present': amenitiesPresent,
        'agent_pitch': agentPitch,
        'status': status,
      };
}

class EscrowViewing {
  final String id;
  final String requestId;
  final String matchId;
  final String companyId;
  final String? tenantId;
  final String agentId;
  final DateTime viewingDate;
  final String viewingTime;
  final String meetingPoint;
  final double escrowFee;
  final String escrowStatus; // 'held_in_escrow', 'released_to_agent', 'refunded_to_tenant', 'credited_to_rent'
  final String? tenantFeedback;
  final String? disputeReason;
  final DateTime createdAt;

  const EscrowViewing({
    required this.id,
    required this.requestId,
    required this.matchId,
    required this.companyId,
    this.tenantId,
    required this.agentId,
    required this.viewingDate,
    required this.viewingTime,
    required this.meetingPoint,
    this.escrowFee = 2500,
    this.escrowStatus = 'held_in_escrow',
    this.tenantFeedback,
    this.disputeReason,
    required this.createdAt,
  });

  String get formattedEscrowFee => '₦${NumberFormat('#,##0').format(escrowFee)} (Escrow Protected)';

  factory EscrowViewing.fromJson(Map<String, dynamic> json) {
    return EscrowViewing(
      id: json['id'] as String,
      requestId: json['request_id'] as String,
      matchId: json['match_id'] as String,
      companyId: json['company_id'] as String,
      tenantId: json['tenant_id'] as String?,
      agentId: json['agent_id'] as String,
      viewingDate: DateTime.parse(json['viewing_date'] as String),
      viewingTime: json['viewing_time'] as String? ?? '10:00 AM',
      meetingPoint: json['meeting_point'] as String? ?? 'Estate Security Gate',
      escrowFee: (json['escrow_fee'] as num?)?.toDouble() ?? 2500,
      escrowStatus: json['escrow_status'] as String? ?? 'held_in_escrow',
      tenantFeedback: json['tenant_feedback'] as String?,
      disputeReason: json['dispute_reason'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'request_id': requestId,
        'match_id': matchId,
        'company_id': companyId,
        'tenant_id': tenantId,
        'agent_id': agentId,
        'viewing_date': DateFormat('yyyy-MM-dd').format(viewingDate),
        'viewing_time': viewingTime,
        'meeting_point': meetingPoint,
        'escrow_fee': escrowFee,
        'escrow_status': escrowStatus,
        'tenant_feedback': tenantFeedback,
        'dispute_reason': disputeReason,
      };
}
