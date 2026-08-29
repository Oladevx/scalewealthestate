import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/company_provider.dart';
import 'package:scalewealthestate/services/scalematch_service.dart';

final scaleMatchServiceProvider = Provider<ScaleMatchService>((ref) {
  return ScaleMatchService(Supabase.instance.client);
});

class ScaleMatchState {
  final List<HouseRequest> requests;
  final bool isLoading;
  final String? errorMessage;
  final String? selectedRequestId;

  const ScaleMatchState({
    this.requests = const [],
    this.isLoading = false,
    this.errorMessage,
    this.selectedRequestId,
  });

  ScaleMatchState copyWith({
    List<HouseRequest>? requests,
    bool? isLoading,
    String? errorMessage,
    String? selectedRequestId,
  }) {
    return ScaleMatchState(
      requests: requests ?? this.requests,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      selectedRequestId: selectedRequestId ?? this.selectedRequestId,
    );
  }

  HouseRequest? get selectedRequest {
    if (selectedRequestId == null) return null;
    return requests.cast<HouseRequest?>().firstWhere(
          (r) => r?.id == selectedRequestId,
          orElse: () => null,
        );
  }
}

class ScaleMatchNotifier extends Notifier<ScaleMatchState> {
  late final ScaleMatchService _service;

  @override
  ScaleMatchState build() {
    _service = ref.watch(scaleMatchServiceProvider);
    loadRequests();
    return const ScaleMatchState(isLoading: true);
  }

  Future<void> loadRequests() async {
    state = state.copyWith(isLoading: true);
    final company = ref.read(companyProvider).company;
    final companyId = company?.id ?? 'demo-company-id';

    final list = await _service.getOpenRequests(companyId: companyId);
    state = state.copyWith(
      requests: list,
      isLoading: false,
      selectedRequestId: list.isNotEmpty ? list.first.id : null,
    );
  }

  void selectRequest(String requestId) {
    state = state.copyWith(selectedRequestId: requestId);
  }

  Future<bool> createRequest({
    required String seekerName,
    required String seekerPhone,
    String? seekerEmail,
    String purpose = 'rent',
    required String propertyType,
    required List<String> targetLocations,
    required double budgetMin,
    required double budgetMax,
    List<String> mustHaveAmenities = const [],
    String moveInTimeline = 'within_30_days',
    String? additionalNotes,
  }) async {
    final company = ref.read(companyProvider).company;
    final companyId = company?.id ?? 'demo-company-id';

    final created = await _service.createHouseRequest(
      companyId: companyId,
      seekerName: seekerName,
      seekerPhone: seekerPhone,
      seekerEmail: seekerEmail,
      purpose: purpose,
      propertyType: propertyType,
      targetLocations: targetLocations,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      mustHaveAmenities: mustHaveAmenities,
      moveInTimeline: moveInTimeline,
      additionalNotes: additionalNotes,
    );

    if (created != null) {
      state = state.copyWith(
        requests: [created, ...state.requests],
        selectedRequestId: created.id,
      );
      return true;
    }
    return false;
  }

  Future<bool> submitMatchProposal({
    required String requestId,
    required String agentId,
    String? propertyId,
    required String propertyTitle,
    required String propertyLocation,
    required double annualRent,
    double legalFee = 0,
    double agencyFee = 0,
    double cautionDeposit = 0,
    double serviceCharge = 0,
    required double totalPackage,
    required MandateType mandateType,
    String? videoTourUrl,
    List<String> photos = const [],
    List<String> amenitiesPresent = const [],
    String? agentPitch,
  }) async {
    final company = ref.read(companyProvider).company;
    final companyId = company?.id ?? 'demo-company-id';

    final match = await _service.submitMatchProposal(
      requestId: requestId,
      companyId: companyId,
      agentId: agentId,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      propertyLocation: propertyLocation,
      annualRent: annualRent,
      legalFee: legalFee,
      agencyFee: agencyFee,
      cautionDeposit: cautionDeposit,
      serviceCharge: serviceCharge,
      totalPackage: totalPackage,
      mandateType: mandateType,
      videoTourUrl: videoTourUrl,
      photos: photos,
      amenitiesPresent: amenitiesPresent,
      agentPitch: agentPitch,
    );

    if (match != null) {
      await loadRequests();
      return true;
    }
    return false;
  }
}

final scaleMatchProvider = NotifierProvider<ScaleMatchNotifier, ScaleMatchState>(() {
  return ScaleMatchNotifier();
});
