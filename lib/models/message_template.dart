import 'package:flutter/foundation.dart';

@immutable
class MessageTemplate {
  final String id;
  final String companyId;
  final String name;
  final String channel; // 'whatsapp', 'sms', 'email'
  final String body;
  final List<String> variables;
  final DateTime createdAt;

  const MessageTemplate({
    required this.id,
    required this.companyId,
    required this.name,
    required this.channel,
    required this.body,
    this.variables = const [],
    required this.createdAt,
  });

  factory MessageTemplate.fromJson(Map<String, dynamic> json) {
    return MessageTemplate(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      name: json['name'] as String,
      channel: json['channel'] as String? ?? 'whatsapp',
      body: json['body'] as String,
      variables: (json['variables'] as List?)?.map((v) => v as String).toList() ?? const [],
      createdAt: DateTime.parse(json['created_at'] as String? ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_id': companyId,
      'name': name,
      'channel': channel,
      'body': body,
      'variables': variables,
      'created_at': createdAt.toIso8601String(),
    };
  }

  MessageTemplate copyWith({
    String? id,
    String? companyId,
    String? name,
    String? channel,
    String? body,
    List<String>? variables,
    DateTime? createdAt,
  }) {
    return MessageTemplate(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      channel: channel ?? this.channel,
      body: body ?? this.body,
      variables: variables ?? this.variables,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Auto-fills template variables with actual values
  String render(Map<String, String> values) {
    String rendered = body;
    values.forEach((key, value) {
      rendered = rendered.replaceAll('{$key}', value);
    });
    return rendered;
  }
}
