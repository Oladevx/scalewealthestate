import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

class PropertyState {
  final List<Property> properties;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;

  const PropertyState({
    this.properties = const [],
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 0,
    this.hasMore = true,
  });

  PropertyState copyWith({
    List<Property>? properties,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
  }) {
    return PropertyState(
      properties: properties ?? this.properties,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class PropertyNotifier extends Notifier<PropertyState> {
  late final SupabaseService _supabaseService;
  String? _loadedCompanyId;
  PropertyState? _lastState;

  @override
  PropertyState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    
    final selectedCompanyId = ref.watch(selectedCompanyIdProvider);
    final authCompanyId = ref.watch(authProvider).profile?.companyId;
    final companyId = selectedCompanyId ?? authCompanyId ?? '';

    if (companyId.isEmpty) {
      _loadedCompanyId = null;
      _lastState = null;
      return const PropertyState();
    }
    if (_loadedCompanyId != companyId) {
      _loadedCompanyId = companyId;
      _lastState = null;
      Future.microtask(() => loadProperties(companyId));
      return const PropertyState(isLoading: true);
    }
    return _lastState ?? const PropertyState();
  }

  @override
  set state(PropertyState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  Future<void> loadProperties(String companyId, {int page = 0, bool append = false, int pageSize = 25}) async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _supabaseService.getProperties(companyId: companyId, page: page, pageSize: pageSize);
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final combinedList = append ? [...state.properties, ...list] : list;
      state = PropertyState(
        properties: combinedList,
        isLoading: false,
        currentPage: page,
        hasMore: list.length >= pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadInitial(String companyId) async {
    await loadProperties(companyId, page: 0, append: false);
  }

  Future<void> loadMore(String companyId) async {
    if (!state.hasMore || state.isLoading) return;
    await loadProperties(companyId, page: state.currentPage + 1, append: true);
  }

  Future<bool> createProperty({
    required String title,
    String? description,
    String? location,
    required double price,
    required PropertyStatus status,
    required List<Uint8List> imageBytesList,
    required List<String> imageNames,
    String? videoUrl,
    String? assignedPartnerId,
    required CommissionType commissionType,
    required double commissionValue,
    String? targetAudience,
    PropertyType propertyType = PropertyType.house,
    int? bedrooms,
    int? bathrooms,
    double? landSizeSquareMeters,
    double? buildingSizeSquareMeters,
    List<String> amenities = const [],
    int? parkingSpaces,
    int? yearBuilt,
    String? floorPlan,
  }) async {
    final profile = ref.read(authProvider).profile;
    final companyId = profile?.companyId;
    if (companyId == null) {
      state = state.copyWith(errorMessage: 'Authentication error: Company ID not found.');
      return false;
    }

    final company = ref.read(authProvider).company;
    if (company != null) {
      final plan = company.plan;
      if (state.properties.length >= plan.maxListings) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Listing limit reached. Your plan (${plan.name}) allows up to ${plan.maxListings} listings. Please upgrade your plan or request a dedicated app.',
        );
        return false;
      }
    }

    state = state.copyWith(isLoading: true);
    try {
      // 1. Insert property first to get database generated property ID
      final insertData = {
        'company_id': companyId,
        'title': title,
        'description': description,
        'location': location,
        'price': price,
        'status': status.value,
        'images': <String>[], // Start with empty images list
        'video_url': videoUrl,
        'assigned_partner_id': assignedPartnerId,
        'created_by': profile!.id,
        'commission_type': commissionType.value,
        'commission_value': commissionValue,
        'target_audience': targetAudience,
        'property_type': propertyType.value,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'land_size_square_meters': landSizeSquareMeters,
        'building_size_square_meters': buildingSizeSquareMeters,
        'amenities': amenities,
        'parking_spaces': parkingSpaces,
        'year_built': yearBuilt,
        'floor_plan': floorPlan,
      };

      final insertedRaw = await _supabaseService.insert('properties', insertData);
      final insertedProperty = Property.fromJson(insertedRaw);
      final propertyId = insertedProperty.id;

      // 2. Upload images if any are selected
      final List<String> uploadedUrls = [];
      for (int i = 0; i < imageBytesList.length; i++) {
        final bytes = imageBytesList[i];
        final name = imageNames[i];
        final extension = name.split('.').last.toLowerCase();
        final path = 'properties/$propertyId/${DateTime.now().millisecondsSinceEpoch}_$i.$extension';
        
        final url = await _supabaseService.uploadFile(
          'company-assets',
          path,
          bytes,
          mimeType: 'image/$extension',
        );
        uploadedUrls.add(url);
      }

      // 3. Update property with uploaded image URLs
      Property finalProperty = insertedProperty;
      if (uploadedUrls.isNotEmpty) {
        final updatedRaw = await _supabaseService.update('properties', propertyId, {
          'images': uploadedUrls,
        });
        finalProperty = Property.fromJson(updatedRaw);
      }

      // 4. Update state
      final currentList = List<Property>.from(state.properties);
      currentList.insert(0, finalProperty);
      state = PropertyState(properties: currentList, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateProperty({
    required String id,
    required String title,
    String? description,
    String? location,
    required double price,
    required PropertyStatus status,
    required List<String> existingImages,
    required List<Uint8List> newImageBytesList,
    required List<String> newImageNames,
    String? videoUrl,
    String? assignedPartnerId,
    required CommissionType commissionType,
    required double commissionValue,
    String? targetAudience,
    PropertyType? propertyType,
    int? bedrooms,
    int? bathrooms,
    double? landSizeSquareMeters,
    double? buildingSizeSquareMeters,
    List<String>? amenities,
    int? parkingSpaces,
    int? yearBuilt,
    String? floorPlan,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      // 1. Upload new images if any
      final List<String> uploadedUrls = List<String>.from(existingImages);
      for (int i = 0; i < newImageBytesList.length; i++) {
        final bytes = newImageBytesList[i];
        final name = newImageNames[i];
        final extension = name.split('.').last.toLowerCase();
        final path = 'properties/$id/${DateTime.now().millisecondsSinceEpoch}_new_$i.$extension';
        
        final url = await _supabaseService.uploadFile(
          'company-assets',
          path,
          bytes,
          mimeType: 'image/$extension',
        );
        uploadedUrls.add(url);
      }

      // 2. Update property row
      final updateData = {
        'title': title,
        'description': description,
        'location': location,
        'price': price,
        'status': status.value,
        'images': uploadedUrls,
        'video_url': videoUrl,
        'assigned_partner_id': assignedPartnerId,
        'commission_type': commissionType.value,
        'commission_value': commissionValue,
        'target_audience': targetAudience,
        if (propertyType != null) 'property_type': propertyType.value,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'land_size_square_meters': landSizeSquareMeters,
        'building_size_square_meters': buildingSizeSquareMeters,
        'amenities': amenities,
        'parking_spaces': parkingSpaces,
        'year_built': yearBuilt,
        'floor_plan': floorPlan,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRaw = await _supabaseService.update('properties', id, updateData);
      final updatedProperty = Property.fromJson(updatedRaw);

      // 3. Update state
      final currentList = state.properties.map((p) => p.id == id ? updatedProperty : p).toList();
      state = PropertyState(properties: currentList, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteProperty(String id) async {
    state = state.copyWith(isLoading: true);
    try {
      await _supabaseService.delete('properties', id);
      final currentList = state.properties.where((p) => p.id != id).toList();
      state = PropertyState(properties: currentList, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final propertyProvider = NotifierProvider<PropertyNotifier, PropertyState>(() {
  return PropertyNotifier();
});
