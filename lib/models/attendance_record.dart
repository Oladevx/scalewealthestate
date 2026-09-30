import 'package:intl/intl.dart';

class AttendanceRecord {
  final String id;
  final String companyId;
  final String userId;
  final String workDate;
  final DateTime clockInAt;
  final DateTime? clockOutAt;
  final String workMode; // 'office', 'field', 'remote'
  final String status; // 'clocked_in', 'clocked_out', 'on_break'
  final bool isLate;
  final double? locationLat;
  final double? locationLng;
  final String? locationName;
  final double? clockOutLat;
  final double? clockOutLng;
  final String? clockOutLocationName;
  final String? propertyId;
  final String? propertyName;
  final String? notes;
  final int totalMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined / Associated Staff Details
  final String? staffName;
  final String? staffEmail;
  final String? staffRole;

  const AttendanceRecord({
    required this.id,
    required this.companyId,
    required this.userId,
    required this.workDate,
    required this.clockInAt,
    this.clockOutAt,
    this.workMode = 'office',
    this.status = 'clocked_in',
    this.isLate = false,
    this.locationLat,
    this.locationLng,
    this.locationName,
    this.clockOutLat,
    this.clockOutLng,
    this.clockOutLocationName,
    this.propertyId,
    this.propertyName,
    this.notes,
    this.totalMinutes = 0,
    required this.createdAt,
    required this.updatedAt,
    this.staffName,
    this.staffEmail,
    this.staffRole,
  });

  bool get isClockedIn => status == 'clocked_in' && clockOutAt == null;
  bool get isFieldWork => workMode == 'field';

  Duration get duration {
    if (clockOutAt != null) {
      return clockOutAt!.difference(clockInAt);
    }
    return DateTime.now().difference(clockInAt);
  }

  String get durationFormatted {
    final d = duration;
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  String get workModeLabel {
    switch (workMode.toLowerCase()) {
      case 'field':
        if (propertyName != null && propertyName!.isNotEmpty) {
          return '🚗 Inspection: $propertyName';
        }
        return '🚗 Field / Inspection';
      case 'remote':
        return '💻 Remote Work';
      case 'office':
      default:
        return '🏢 Office Duty';
    }
  }

  String get formattedClockIn {
    return DateFormat('h:mm a').format(clockInAt.toLocal());
  }

  String get formattedClockOut {
    if (clockOutAt == null) return 'Active Shift';
    return DateFormat('h:mm a').format(clockOutAt!.toLocal());
  }

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    // Extract joined profile data if present
    String? sName;
    String? sEmail;
    String? sRole;
    if (json['profiles'] != null && json['profiles'] is Map) {
      final p = json['profiles'] as Map<String, dynamic>;
      sName = p['full_name'] as String?;
      sEmail = p['email'] as String?;
      sRole = p['role'] as String?;
    } else {
      sName = json['staff_name'] as String?;
      sEmail = json['staff_email'] as String?;
      sRole = json['staff_role'] as String?;
    }

    return AttendanceRecord(
      id: json['id'] as String? ?? '',
      companyId: json['company_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      workDate: json['work_date'] as String? ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
      clockInAt: DateTime.tryParse(json['clock_in_at'] as String? ?? '') ?? DateTime.now(),
      clockOutAt: json['clock_out_at'] != null ? DateTime.tryParse(json['clock_out_at'] as String) : null,
      workMode: json['work_mode'] as String? ?? 'office',
      status: json['status'] as String? ?? 'clocked_in',
      isLate: json['is_late'] as bool? ?? false,
      locationLat: (json['location_lat'] as num?)?.toDouble(),
      locationLng: (json['location_lng'] as num?)?.toDouble(),
      locationName: json['location_name'] as String?,
      clockOutLat: (json['clock_out_lat'] as num?)?.toDouble(),
      clockOutLng: (json['clock_out_lng'] as num?)?.toDouble(),
      clockOutLocationName: json['clock_out_location_name'] as String?,
      propertyId: json['property_id'] as String?,
      propertyName: json['property_name'] as String?,
      notes: json['notes'] as String?,
      totalMinutes: (json['total_minutes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ?? DateTime.now(),
      staffName: sName,
      staffEmail: sEmail,
      staffRole: sRole,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_id': companyId,
      'user_id': userId,
      'work_date': workDate,
      'clock_in_at': clockInAt.toIso8601String(),
      if (clockOutAt != null) 'clock_out_at': clockOutAt!.toIso8601String(),
      'work_mode': workMode,
      'status': status,
      'is_late': isLate,
      if (locationLat != null) 'location_lat': locationLat,
      if (locationLng != null) 'location_lng': locationLng,
      if (locationName != null) 'location_name': locationName,
      if (clockOutLat != null) 'clock_out_lat': clockOutLat,
      if (clockOutLng != null) 'clock_out_lng': clockOutLng,
      if (clockOutLocationName != null) 'clock_out_location_name': clockOutLocationName,
      if (propertyId != null) 'property_id': propertyId,
      if (propertyName != null) 'property_name': propertyName,
      if (notes != null) 'notes': notes,
      'total_minutes': totalMinutes,
    };
  }

  AttendanceRecord copyWith({
    String? id,
    String? companyId,
    String? userId,
    String? workDate,
    DateTime? clockInAt,
    DateTime? clockOutAt,
    String? workMode,
    String? status,
    bool? isLate,
    double? locationLat,
    double? locationLng,
    String? locationName,
    double? clockOutLat,
    double? clockOutLng,
    String? clockOutLocationName,
    String? propertyId,
    String? propertyName,
    String? notes,
    int? totalMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? staffName,
    String? staffEmail,
    String? staffRole,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      userId: userId ?? this.userId,
      workDate: workDate ?? this.workDate,
      clockInAt: clockInAt ?? this.clockInAt,
      clockOutAt: clockOutAt ?? this.clockOutAt,
      workMode: workMode ?? this.workMode,
      status: status ?? this.status,
      isLate: isLate ?? this.isLate,
      locationLat: locationLat ?? this.locationLat,
      locationLng: locationLng ?? this.locationLng,
      locationName: locationName ?? this.locationName,
      clockOutLat: clockOutLat ?? this.clockOutLat,
      clockOutLng: clockOutLng ?? this.clockOutLng,
      clockOutLocationName: clockOutLocationName ?? this.clockOutLocationName,
      propertyId: propertyId ?? this.propertyId,
      propertyName: propertyName ?? this.propertyName,
      notes: notes ?? this.notes,
      totalMinutes: totalMinutes ?? this.totalMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      staffName: staffName ?? this.staffName,
      staffEmail: staffEmail ?? this.staffEmail,
      staffRole: staffRole ?? this.staffRole,
    );
  }
}
