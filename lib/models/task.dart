import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

@immutable
class AgentTask {
  final String id;
  final String companyId;
  final String assignedTo;
  final String? assignedBy;
  final String? leadId;
  final String? propertyId;
  final String title;
  final String? description;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AgentTask({
    required this.id,
    required this.companyId,
    required this.assignedTo,
    this.assignedBy,
    this.leadId,
    this.propertyId,
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.pending,
    this.dueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AgentTask.fromJson(Map<String, dynamic> json) {
    return AgentTask(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      assignedTo: json['assigned_to'] as String,
      assignedBy: json['assigned_by'] as String?,
      leadId: json['lead_id'] as String?,
      propertyId: json['property_id'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      priority: TaskPriority.fromString(json['priority'] as String? ?? 'medium'),
      status: TaskStatus.fromString(json['status'] as String? ?? 'pending'),
      dueDate: json['due_date'] != null ? DateTime.parse(json['due_date'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String? ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] as String? ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_id': companyId,
      'assigned_to': assignedTo,
      'assigned_by': assignedBy,
      'lead_id': leadId,
      'property_id': propertyId,
      'title': title,
      'description': description,
      'priority': priority.value,
      'status': status.value,
      'due_date': dueDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  AgentTask copyWith({
    String? id,
    String? companyId,
    String? assignedTo,
    String? assignedBy,
    String? leadId,
    String? propertyId,
    String? title,
    String? description,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AgentTask(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedBy: assignedBy ?? this.assignedBy,
      leadId: leadId ?? this.leadId,
      propertyId: propertyId ?? this.propertyId,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
