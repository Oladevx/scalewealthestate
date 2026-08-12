library;

import 'package:flutter/material.dart';

/// Property Type categories
enum PropertyType {
  land('land', 'Land', Icons.landscape_rounded),
  house('house', 'House', Icons.home_rounded),
  apartment('apartment', 'Apartment', Icons.apartment_rounded),
  commercial('commercial', 'Commercial', Icons.storefront_rounded),
  mixedUse('mixed_use', 'Mixed Use', Icons.domain_rounded);

  const PropertyType(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static PropertyType fromString(String? value) {
    return PropertyType.values.firstWhere(
      (t) => t.value == value,
      orElse: () => PropertyType.house,
    );
  }
}

/// User roles in the system
enum UserRole {
  admin('admin', 'Admin'),
  manager('manager', 'Manager'),
  marketer('marketer', 'Marketer / Agent'),
  partner('partner', 'Partner'),
  buyer('buyer', 'Buyer'),
  platformAdmin('platform_admin', 'Platform Admin');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.buyer,
    );
  }
}

/// Property listing status
enum PropertyStatus {
  available('available', 'Available'),
  reserved('reserved', 'Reserved'),
  sold('sold', 'Sold');

  const PropertyStatus(this.value, this.label);
  final String value;
  final String label;

  static PropertyStatus fromString(String value) {
    return PropertyStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => PropertyStatus.available,
    );
  }
}

/// Lead pipeline stages
enum LeadStage {
  newLead('new', 'New'),
  contacted('contacted', 'Contacted'),
  inspectionBooked('inspection_booked', 'Inspection Booked'),
  negotiation('negotiation', 'Negotiation'),
  closed('closed', 'Closed'),
  lost('lost', 'Lost');

  const LeadStage(this.value, this.label);
  final String value;
  final String label;

  static LeadStage fromString(String value) {
    return LeadStage.values.firstWhere(
      (s) => s.value == value,
      orElse: () => LeadStage.newLead,
    );
  }
}

/// Commission status
enum CommissionStatus {
  pending('pending', 'Pending'),
  approved('approved', 'Approved'),
  paid('paid', 'Paid'),
  disputed('disputed', 'Disputed');

  const CommissionStatus(this.value, this.label);
  final String value;
  final String label;

  static CommissionStatus fromString(String value) {
    return CommissionStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => CommissionStatus.pending,
    );
  }
}

/// Inspection status
enum InspectionStatus {
  pending('pending', 'Pending'),
  confirmed('confirmed', 'Confirmed'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled'),
  noShow('no_show', 'No Show');

  const InspectionStatus(this.value, this.label);
  final String value;
  final String label;

  static InspectionStatus fromString(String value) {
    return InspectionStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => InspectionStatus.pending,
    );
  }
}

/// Partner account status
enum PartnerStatus {
  pending('pending', 'Pending'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  const PartnerStatus(this.value, this.label);
  final String value;
  final String label;

  static PartnerStatus fromString(String value) {
    return PartnerStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => PartnerStatus.pending,
    );
  }
}

/// Transaction types
enum TransactionType {
  credit('credit', 'Credit'),
  debit('debit', 'Debit'),
  withdrawal('withdrawal', 'Withdrawal');

  const TransactionType(this.value, this.label);
  final String value;
  final String label;

  static TransactionType fromString(String value) {
    return TransactionType.values.firstWhere(
      (s) => s.value == value,
      orElse: () => TransactionType.credit,
    );
  }
}

/// Commission calculation type
enum CommissionType {
  percentage('percentage', 'Percentage'),
  flatFee('flat_fee', 'Flat Fee');

  const CommissionType(this.value, this.label);
  final String value;
  final String label;

  static CommissionType fromString(String value) {
    return CommissionType.values.firstWhere(
      (s) => s.value == value,
      orElse: () => CommissionType.percentage,
    );
  }
}

/// Deal transaction lifecycle status
enum TransactionStatus {
  offerMade('offer_made', 'Offer Made', Colors.blue),
  offerAccepted('offer_accepted', 'Offer Accepted', Colors.indigo),
  depositPaid('deposit_paid', 'Deposit Paid', Colors.amber),
  inProgress('in_progress', 'In Progress', Colors.orange),
  completed('completed', 'Completed', Colors.green),
  cancelled('cancelled', 'Cancelled', Colors.red),
  pending('pending', 'Pending', Colors.amber),
  rejected('rejected', 'Rejected', Colors.red);

  const TransactionStatus(this.value, this.label, this.color);
  final String value;
  final String label;
  final Color color;

  static TransactionStatus fromString(String value) {
    return TransactionStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => TransactionStatus.offerMade,
    );
  }
}

/// Types of documents generated in the system
enum DocumentType {
  offerLetter('offer_letter', 'Offer Letter'),
  receipt('receipt', 'Receipt'),
  tenancyAgreement('tenancy_agreement', 'Tenancy Agreement'),
  purchaseAgreement('purchase_agreement', 'Purchase Agreement'),
  commissionStatement('commission_statement', 'Commission Statement');

  const DocumentType(this.value, this.label);
  final String value;
  final String label;

  static DocumentType fromString(String value) {
    return DocumentType.values.firstWhere(
      (d) => d.value == value,
      orElse: () => DocumentType.offerLetter,
    );
  }
}

/// Agent task priority
enum TaskPriority {
  low('low', 'Low', Colors.blue),
  medium('medium', 'Medium', Colors.orange),
  high('high', 'High', Colors.deepOrange),
  urgent('urgent', 'Urgent', Colors.red);

  const TaskPriority(this.value, this.label, this.color);
  final String value;
  final String label;
  final Color color;

  static TaskPriority fromString(String value) {
    return TaskPriority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// Agent task status
enum TaskStatus {
  pending('pending', 'Pending'),
  inProgress('in_progress', 'In Progress'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled');

  const TaskStatus(this.value, this.label);
  final String value;
  final String label;

  static TaskStatus fromString(String value) {
    return TaskStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => TaskStatus.pending,
    );
  }
}

