import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

@immutable
class PaymentRecord {
  final String id;
  final String transactionId;
  final double amount;
  final String paymentMethod; // 'bank_transfer', 'cash', 'paystack', 'cheque'
  final String? reference;
  final DateTime paymentDate;
  final String? verifiedBy;
  final String? receiptUrl;

  const PaymentRecord({
    required this.id,
    required this.transactionId,
    required this.amount,
    required this.paymentMethod,
    this.reference,
    required this.paymentDate,
    this.verifiedBy,
    this.receiptUrl,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: json['id']?.toString() ?? '',
      transactionId: json['transaction_id'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['payment_method'] as String? ?? 'bank_transfer',
      reference: json['reference'] as String?,
      paymentDate: json['payment_date'] != null
          ? DateTime.tryParse(json['payment_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      verifiedBy: json['verified_by'] as String?,
      receiptUrl: json['receipt_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'amount': amount,
      'payment_method': paymentMethod,
      'reference': reference,
      'payment_date': paymentDate.toIso8601String(),
      'verified_by': verifiedBy,
      'receipt_url': receiptUrl,
    };
  }
}

@immutable
class Transaction {
  final String id;
  final String companyId;
  final String leadId;
  final String propertyId;
  final String? buyerId;
  final String? partnerId;
  final String? assignedAgentId;
  final TransactionStatus status;
  final double agreedPrice;
  final double depositAmount;
  final double totalPaid;
  final double balanceDue;
  final DateTime? offerDate;
  final DateTime? acceptanceDate;
  final DateTime? completionDate;
  final String? notes;
  final List<PaymentRecord> payments;
  final String? commissionId;
  final TransactionType type;
  final double? balanceAfter;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Transaction({
    required this.id,
    required this.companyId,
    required this.leadId,
    required this.propertyId,
    this.buyerId,
    this.partnerId,
    this.assignedAgentId,
    required this.status,
    required this.agreedPrice,
    this.depositAmount = 0.0,
    required this.totalPaid,
    required this.balanceDue,
    this.offerDate,
    this.acceptanceDate,
    this.completionDate,
    this.notes,
    this.payments = const [],
    this.commissionId,
    this.type = TransactionType.credit,
    this.balanceAfter,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  double get amount => agreedPrice;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    var paymentsList = <PaymentRecord>[];
    if (json['payments'] != null && json['payments'] is List) {
      paymentsList = (json['payments'] as List)
          .map((p) => PaymentRecord.fromJson(p as Map<String, dynamic>))
          .toList();
    }

    final agreed = (json['agreed_price'] as num? ?? json['amount'] as num? ?? 0.0).toDouble();
    final paid = (json['total_paid'] as num? ?? (json['type'] == 'debit' ? 0.0 : agreed)).toDouble();
    final due = (json['balance_due'] as num? ?? (agreed - paid)).toDouble();

    return Transaction(
      id: json['id']?.toString() ?? '',
      companyId: json['company_id']?.toString() ?? '',
      leadId: json['lead_id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      buyerId: json['buyer_id'] as String?,
      partnerId: json['partner_id'] as String?,
      assignedAgentId: json['assigned_agent_id'] as String?,
      status: TransactionStatus.fromString(json['status'] as String? ?? 'offer_made'),
      agreedPrice: agreed,
      depositAmount: (json['deposit_amount'] as num? ?? 0.0).toDouble(),
      totalPaid: paid,
      balanceDue: due,
      offerDate: json['offer_date'] != null ? DateTime.tryParse(json['offer_date'].toString()) : null,
      acceptanceDate: json['acceptance_date'] != null ? DateTime.tryParse(json['acceptance_date'].toString()) : null,
      completionDate: json['completion_date'] != null ? DateTime.tryParse(json['completion_date'].toString()) : null,
      notes: json['notes'] as String?,
      payments: paymentsList,
      commissionId: json['commission_id'] as String?,
      type: TransactionType.fromString(json['type'] as String? ?? 'credit'),
      balanceAfter: (json['balance_after'] as num?)?.toDouble(),
      description: json['description'] as String?,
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
      'lead_id': leadId,
      'property_id': propertyId,
      'buyer_id': buyerId,
      'partner_id': partnerId,
      'assigned_agent_id': assignedAgentId,
      'status': status.value,
      'agreed_price': agreedPrice,
      'deposit_amount': depositAmount,
      'total_paid': totalPaid,
      'balance_due': balanceDue,
      'offer_date': offerDate?.toIso8601String(),
      'acceptance_date': acceptanceDate?.toIso8601String(),
      'completion_date': completionDate?.toIso8601String(),
      'notes': notes,
      'payments': payments.map((p) => p.toJson()).toList(),
      'commission_id': commissionId,
      'type': type.value,
      'amount': agreedPrice,
      'balance_after': balanceAfter,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Transaction copyWith({
    String? id,
    String? companyId,
    String? leadId,
    String? propertyId,
    String? buyerId,
    String? partnerId,
    String? assignedAgentId,
    TransactionStatus? status,
    double? agreedPrice,
    double? depositAmount,
    double? totalPaid,
    double? balanceDue,
    DateTime? offerDate,
    DateTime? acceptanceDate,
    DateTime? completionDate,
    String? notes,
    List<PaymentRecord>? payments,
    String? commissionId,
    TransactionType? type,
    double? balanceAfter,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      leadId: leadId ?? this.leadId,
      propertyId: propertyId ?? this.propertyId,
      buyerId: buyerId ?? this.buyerId,
      partnerId: partnerId ?? this.partnerId,
      assignedAgentId: assignedAgentId ?? this.assignedAgentId,
      status: status ?? this.status,
      agreedPrice: agreedPrice ?? this.agreedPrice,
      depositAmount: depositAmount ?? this.depositAmount,
      totalPaid: totalPaid ?? this.totalPaid,
      balanceDue: balanceDue ?? this.balanceDue,
      offerDate: offerDate ?? this.offerDate,
      acceptanceDate: acceptanceDate ?? this.acceptanceDate,
      completionDate: completionDate ?? this.completionDate,
      notes: notes ?? this.notes,
      payments: payments ?? this.payments,
      commissionId: commissionId ?? this.commissionId,
      type: type ?? this.type,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
