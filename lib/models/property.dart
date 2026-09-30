import 'package:flutter/foundation.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

@immutable
class Property {
  final String id;
  final String companyId;
  final String title;
  final String? description;
  final String? location;
  final double price;
  final PropertyStatus status;
  final List<String> images;
  final String? videoUrl;
  final String? assignedPartnerId;
  final String? createdBy;
  final CommissionType commissionType;
  final double commissionValue;
  final String? targetAudience;
  final bool isPublicMarketplace;

  // Phase 4 additions
  final PropertyType propertyType;
  final int? bedrooms;
  final int? bathrooms;
  final double? landSizeSquareMeters;
  final double? buildingSizeSquareMeters;
  final List<String> amenities;
  final double? latitude;
  final double? longitude;
  final String? floorPlan;
  final int? yearBuilt;
  final int? parkingSpaces;

  final DateTime createdAt;
  final DateTime updatedAt;

  const Property({
    required this.id,
    required this.companyId,
    required this.title,
    this.description,
    this.location,
    required this.price,
    required this.status,
    required this.images,
    this.videoUrl,
    this.assignedPartnerId,
    this.createdBy,
    required this.commissionType,
    required this.commissionValue,
    this.targetAudience,
    this.isPublicMarketplace = true,
    this.propertyType = PropertyType.house,
    this.bedrooms,
    this.bathrooms,
    this.landSizeSquareMeters,
    this.buildingSizeSquareMeters,
    this.amenities = const [],
    this.latitude,
    this.longitude,
    this.floorPlan,
    this.yearBuilt,
    this.parkingSpaces,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Property.fromJson(Map<String, dynamic> json) {
    return Property(
      id: json['id']?.toString() ?? '',
      companyId: json['company_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled Property',
      description: json['description'] as String?,
      location: json['location'] as String?,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      status: PropertyStatus.fromString(json['status']?.toString() ?? 'available'),
      images: json['images'] is List ? List<String>.from((json['images'] as List).map((e) => e.toString())) : [],
      videoUrl: json['video_url'] as String?,
      assignedPartnerId: json['assigned_partner_id'] as String?,
      createdBy: json['created_by'] as String?,
      commissionType: CommissionType.fromString(json['commission_type'] as String? ?? 'percentage'),
      commissionValue: (json['commission_value'] as num? ?? 5.0).toDouble(),
      targetAudience: json['target_audience'] as String?,
      isPublicMarketplace: (json['is_public_marketplace'] as bool?) ?? true,
      propertyType: PropertyType.fromString(json['property_type'] as String?),
      bedrooms: (json['bedrooms'] as num?)?.toInt(),
      bathrooms: (json['bathrooms'] as num?)?.toInt(),
      landSizeSquareMeters: (json['land_size_square_meters'] as num?)?.toDouble(),
      buildingSizeSquareMeters: (json['building_size_square_meters'] as num?)?.toDouble(),
      amenities: json['amenities'] is List ? List<String>.from((json['amenities'] as List).map((e) => e.toString())) : [],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      floorPlan: json['floor_plan'] as String?,
      yearBuilt: (json['year_built'] as num?)?.toInt(),
      parkingSpaces: (json['parking_spaces'] as num?)?.toInt(),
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
      'title': title,
      'description': description,
      'location': location,
      'price': price,
      'status': status.value,
      'images': images,
      'video_url': videoUrl,
      'assigned_partner_id': assignedPartnerId,
      'created_by': createdBy,
      'commission_type': commissionType.value,
      'commission_value': commissionValue,
      'target_audience': targetAudience,
      'is_public_marketplace': isPublicMarketplace,
      'property_type': propertyType.value,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'land_size_square_meters': landSizeSquareMeters,
      'building_size_square_meters': buildingSizeSquareMeters,
      'amenities': amenities,
      'latitude': latitude,
      'longitude': longitude,
      'floor_plan': floorPlan,
      'year_built': yearBuilt,
      'parking_spaces': parkingSpaces,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Property copyWith({
    String? id,
    String? companyId,
    String? title,
    String? description,
    String? location,
    double? price,
    PropertyStatus? status,
    List<String>? images,
    String? videoUrl,
    String? assignedPartnerId,
    String? createdBy,
    CommissionType? commissionType,
    double? commissionValue,
    Object? targetAudience = const Object(),
    PropertyType? propertyType,
    int? bedrooms,
    int? bathrooms,
    double? landSizeSquareMeters,
    double? buildingSizeSquareMeters,
    List<String>? amenities,
    double? latitude,
    double? longitude,
    String? floorPlan,
    int? yearBuilt,
    int? parkingSpaces,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Property(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      price: price ?? this.price,
      status: status ?? this.status,
      images: images ?? this.images,
      videoUrl: videoUrl ?? this.videoUrl,
      assignedPartnerId: assignedPartnerId ?? this.assignedPartnerId,
      createdBy: createdBy ?? this.createdBy,
      commissionType: commissionType ?? this.commissionType,
      commissionValue: commissionValue ?? this.commissionValue,
      targetAudience: targetAudience == const Object()
          ? this.targetAudience
          : (targetAudience as String?),
      propertyType: propertyType ?? this.propertyType,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      landSizeSquareMeters: landSizeSquareMeters ?? this.landSizeSquareMeters,
      buildingSizeSquareMeters: buildingSizeSquareMeters ?? this.buildingSizeSquareMeters,
      amenities: amenities ?? this.amenities,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      floorPlan: floorPlan ?? this.floorPlan,
      yearBuilt: yearBuilt ?? this.yearBuilt,
      parkingSpaces: parkingSpaces ?? this.parkingSpaces,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
