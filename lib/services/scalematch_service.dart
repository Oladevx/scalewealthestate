import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:scalewealthestate/models/models.dart';

class ScaleMatchService {
  final SupabaseClient _client;

  ScaleMatchService(this._client);

  /// 1. Create a new tenant demand request
  Future<HouseRequest?> createHouseRequest({
    required String companyId,
    String? userId,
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
    try {
      final payload = {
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
        'status': 'open',
      };

      final response = await _client.from('house_requests').insert(payload).select().single();
      return HouseRequest.fromJson(response);
    } catch (e) {
      debugPrint('Error creating house request: $e');
      return null;
    }
  }

  /// 2. Fetch all open house requests for agents/admins
  Future<List<HouseRequest>> getOpenRequests({required String companyId}) async {
    try {
      final response = await _client
          .from('house_requests')
          .select('*, house_matches(*)')
          .eq('company_id', companyId)
          .order('created_at', ascending: false);

      final list = response as List;
      return list.map((item) {
        final matchesList = (item['house_matches'] as List?)
                ?.map((m) => HouseMatch.fromJson(Map<String, dynamic>.from(m as Map)))
                .toList() ??
            [];
        return HouseRequest.fromJson(Map<String, dynamic>.from(item as Map), matches: matchesList);
      }).toList();
    } catch (e) {
      debugPrint('Error fetching house requests: $e');
      return _getDemoHouseRequests(companyId);
    }
  }

  /// 3. Agent submits a matching property proposal with 60-second video walkthrough
  Future<HouseMatch?> submitMatchProposal({
    required String requestId,
    required String companyId,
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
    try {
      final payload = {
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
        'status': 'pending',
      };

      final response = await _client.from('house_matches').insert(payload).select().single();
      return HouseMatch.fromJson(response);
    } catch (e) {
      debugPrint('Error submitting match proposal: $e');
      return null;
    }
  }

  /// 4. Book an Escrow-Protected Viewing Pass (₦2,500 held in Escrow)
  Future<EscrowViewing?> bookEscrowViewing({
    required String requestId,
    required String matchId,
    required String companyId,
    String? tenantId,
    required String agentId,
    required DateTime viewingDate,
    required String viewingTime,
    required String meetingPoint,
    double escrowFee = 2500,
  }) async {
    try {
      final payload = {
        'request_id': requestId,
        'match_id': matchId,
        'company_id': companyId,
        'tenant_id': tenantId,
        'agent_id': agentId,
        'viewing_date': viewingDate.toIso8601String().substring(0, 10),
        'viewing_time': viewingTime,
        'meeting_point': meetingPoint,
        'escrow_fee': escrowFee,
        'escrow_status': 'held_in_escrow',
      };

      final response = await _client.from('escrow_viewings').insert(payload).select().single();
      return EscrowViewing.fromJson(response);
    } catch (e) {
      debugPrint('Error booking escrow viewing: $e');
      return null;
    }
  }

  /// Demo Fallback data for smooth preview when database is offline
  List<HouseRequest> _getDemoHouseRequests(String companyId) {
    return [
      HouseRequest(
        id: 'req-demo-01',
        companyId: companyId,
        seekerName: 'Tunde Adeleke (Tech Lead)',
        seekerPhone: '+234 803 456 7890',
        seekerEmail: 'tunde.adeleke@example.com',
        purpose: 'rent',
        propertyType: 'flat_2bed',
        targetLocations: ['Gbagada (Phase 2)', 'Yaba (Akoka)', 'Maryland'],
        budgetMin: 2200000,
        budgetMax: 2800000,
        mustHaveAmenities: [
          'Dedicated Prepaid Meter',
          'Treated Borehole Water',
          'Fenced Compound & Security Gate',
          'Flood-Free Road'
        ],
        moveInTimeline: 'immediate',
        additionalNotes: 'Need a serene flat with clean water, no live-in landlord.',
        status: 'open',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        matches: [
          HouseMatch(
            id: 'match-demo-01',
            requestId: 'req-demo-01',
            companyId: companyId,
            agentId: 'agent-01',
            agentName: 'Caleb Abiodun (Verified Partner)',
            agentPhone: '+234 812 345 6789',
            propertyTitle: 'Executive 2-Bed Flat with Pop & Prepaid Meter',
            propertyLocation: 'Gbagada Phase 2, Lagos',
            annualRent: 2500000,
            legalFee: 250000,
            agencyFee: 250000,
            cautionDeposit: 200000,
            serviceCharge: 100000,
            totalPackage: 3300000,
            mandateType: MandateType.directLandlord,
            videoTourUrl: 'https://assets.mixkit.co/videos/preview/mixkit-modern-apartment-living-room-41315-large.mp4',
            photos: [
              'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800',
              'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=800'
            ],
            amenitiesPresent: [
              'Dedicated Prepaid Meter',
              'Treated Borehole Water',
              'Fenced Compound & Security Gate',
              'Flood-Free Road',
              'Dedicated Parking Space'
            ],
            agentPitch: 'Direct Landlord instruction. Key with me. No live-in landlord, water runs 24/7.',
            status: 'shortlisted',
            createdAt: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        ],
      ),
      HouseRequest(
        id: 'req-demo-02',
        companyId: companyId,
        seekerName: 'Ngozi Okonkwo (Banker)',
        seekerPhone: '+234 802 987 6543',
        purpose: 'rent',
        propertyType: 'mini_flat_1bed',
        targetLocations: ['Lekki Phase 1', 'Ikate', 'Agungi'],
        budgetMin: 3000000,
        budgetMax: 4000000,
        mustHaveAmenities: [
          '24/7 Estate Electricity',
          'Dedicated Prepaid Meter',
          'Fenced Compound & Security Gate',
          'Gym & Pool'
        ],
        moveInTimeline: 'within_14_days',
        status: 'open',
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
    ];
  }
}
