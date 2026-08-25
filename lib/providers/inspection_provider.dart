import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/task_provider.dart';
import 'package:scalewealthestate/services/bulk_messaging_service.dart';
import 'package:scalewealthestate/services/supabase_service.dart';
import 'package:scalewealthestate/core/enums/enums.dart';

class InspectionState {
  final List<Inspection> inspections;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;

  const InspectionState({
    this.inspections = const [],
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 0,
    this.hasMore = true,
  });

  InspectionState copyWith({
    List<Inspection>? inspections,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
  }) {
    return InspectionState(
      inspections: inspections ?? this.inspections,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class InspectionNotifier extends Notifier<InspectionState> {
  late final SupabaseService _supabaseService;
  final _secureStorage = const FlutterSecureStorage();
  String? _loadedProfileId;
  InspectionState? _lastState;

  @override
  InspectionState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);
    
    final authState = ref.watch(authProvider);
    final profile = authState.profile;

    if (profile != null) {
      if (_loadedProfileId != profile.id) {
        _loadedProfileId = profile.id;
        _lastState = null;
        Future.microtask(() => loadInspections());
        return const InspectionState(isLoading: true);
      }
      return _lastState ?? const InspectionState();
    } else {
      _loadedProfileId = null;
      _lastState = null;
      return const InspectionState();
    }
  }

  @override
  set state(InspectionState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  /// Loads inspections with pagination based on user's role.
  Future<void> loadInspections({int page = 0, bool append = false, int pageSize = 25}) async {
    final profile = ref.read(authProvider).profile;
    if (profile == null) return;

    state = state.copyWith(isLoading: true);
    try {
      List<Inspection> list;
      if (profile.role == UserRole.buyer) {
        list = await _supabaseService.getInspections(
          buyerId: profile.id,
          page: page,
          pageSize: pageSize,
        );
      } else if (profile.role == UserRole.partner) {
        list = await _supabaseService.getInspections(
          partnerId: profile.id,
          page: page,
          pageSize: pageSize,
        );
      } else {
        list = await _supabaseService.getInspections(
          companyId: profile.companyId,
          page: page,
          pageSize: pageSize,
        );
      }
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final combinedList = append ? [...state.inspections, ...list] : list;
      state = InspectionState(
        inspections: combinedList,
        isLoading: false,
        currentPage: page,
        hasMore: list.length >= pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadInitial() async {
    await loadInspections(page: 0, append: false);
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading) return;
    await loadInspections(page: state.currentPage + 1, append: true);
  }

  /// Books an inspection as a buyer, auto-creating a lead if none exists.
  Future<bool> bookInspection({
    required String propertyId,
    required String scheduledDate,
    required String scheduledTime,
    String? notes,
  }) async {
    final authProfile = ref.read(authProvider).profile;
    if (authProfile == null) {
      state = state.copyWith(errorMessage: 'Authentication error: User profile not found.');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      final leadNotifier = ref.read(leadProvider.notifier);
      final leadState = ref.read(leadProvider);

      // 1. Try to find an existing lead for this buyer & property listing
      Lead? lead = leadState.leads.cast<Lead?>().firstWhere(
            (l) => l?.propertyId == propertyId && l?.buyerId == authProfile.id,
            orElse: () => null,
          );

      // 2. If no lead exists, auto-provision one (checking secure storage for referral attribution)
      if (lead == null) {
        final lastRefCode = await _secureStorage.read(key: 'last_referral_code');
        final lastRefPropId = await _secureStorage.read(key: 'last_referral_property_id');

        String? partnerId;
        String sourceChannel = 'website';

        if (lastRefCode != null && lastRefPropId == propertyId) {
          final partner = await _supabaseService.getProfileByReferralCode(lastRefCode);
          if (partner != null) {
            partnerId = partner.id;
            sourceChannel = 'whatsapp';
          }
        }

        final Map<String, dynamic> leadInsertData = {
          'company_id': authProfile.companyId,
          'property_id': propertyId,
          'partner_id': partnerId,
          'buyer_id': authProfile.id,
          'buyer_name': authProfile.fullName ?? 'Buyer Client',
          'buyer_phone': authProfile.phone ?? '',
          'buyer_email': authProfile.email,
          'source_channel': sourceChannel,
          'stage': LeadStage.newLead.value,
        };

        lead = await _supabaseService.createLead(leadInsertData);
        // Refresh leads in the notifier
        await leadNotifier.loadLeads();
      }

      // 3. Create the inspection record
      final Map<String, dynamic> inspectionInsertData = {
        'company_id': authProfile.companyId,
        'property_id': propertyId,
        'lead_id': lead.id,
        'buyer_id': authProfile.id,
        'partner_id': lead.partnerId,
        'scheduled_date': scheduledDate,
        'scheduled_time': scheduledTime,
        'status': InspectionStatus.pending.value,
        'notes': notes,
      };

      final newInspection = await _supabaseService.createInspection(inspectionInsertData);

      // 4. Update the lead stage to 'inspection_booked'
      await leadNotifier.updateStage(lead.id, LeadStage.inspectionBooked);

      // 5. Send automated confirmation SMS via SmartSMSSolutions / Termii
      if (authProfile.phone != null && authProfile.phone!.isNotEmpty) {
        BulkMessagingService.sendSingleSms(
          phone: authProfile.phone!,
          message:
              'Hello ${authProfile.fullName ?? "Valued Client"}, your property inspection request for $scheduledDate at $scheduledTime has been received. Our team will confirm shortly. - ScaleWealth Estate',
        ).ignore();
      }

      // Update local inspections list
      state = state.copyWith(
        inspections: [newInspection, ...state.inspections],
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Updates an inspection's status (Admin operation).
  Future<bool> updateStatus(
    String inspectionId,
    InspectionStatus status, {
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final updated = await _supabaseService.updateInspectionStatus(
        inspectionId,
        status,
        notes: notes,
      );

      // Update local state
      final updatedList = state.inspections.map((i) {
        return i.id == inspectionId ? updated : i;
      }).toList();

      if (status == InspectionStatus.confirmed) {
        final agentId = updated.assignedAgentId ?? ref.read(authProvider).profile?.id;
        if (agentId != null) {
          ref.read(taskProvider.notifier).createTask(
                title: 'Prepare for site inspection',
                description: 'Site visit confirmed for ${updated.scheduledDate} ${updated.scheduledTime}',
                assignedTo: agentId,
                propertyId: updated.propertyId,
                leadId: updated.leadId,
                priority: TaskPriority.high,
                dueDate: updated.scheduledAt.subtract(const Duration(hours: 1)),
              );
        }

        // Auto-send confirmation SMS to buyer
        Lead? lead;
        if (updated.leadId != null) {
          final leads = ref.read(leadProvider).leads;
          lead = leads.cast<Lead?>().firstWhere((l) => l?.id == updated.leadId, orElse: () => null);
        }

        final buyerPhone = lead?.buyerPhone;
        final buyerName = lead?.buyerName ?? 'Valued Client';
        if (buyerPhone != null && buyerPhone.isNotEmpty) {
          BulkMessagingService.sendInspectionReminderSms(
            buyerPhone: buyerPhone,
            buyerName: buyerName,
            propertyTitle: 'Scheduled Property',
            inspectionDateTime: '${updated.scheduledDate} at ${updated.scheduledTime}',
            agentName: 'Assigned Realtor',
            agentPhone: '0800-SCALEWEALTH',
          ).ignore();
        }
      } else if (status == InspectionStatus.cancelled) {
        Lead? lead;
        if (updated.leadId != null) {
          final leads = ref.read(leadProvider).leads;
          lead = leads.cast<Lead?>().firstWhere((l) => l?.id == updated.leadId, orElse: () => null);
        }

        final buyerPhone = lead?.buyerPhone;
        final buyerName = lead?.buyerName ?? 'Client';
        if (buyerPhone != null && buyerPhone.isNotEmpty) {
          BulkMessagingService.sendSingleSms(
            phone: buyerPhone,
            message:
                'Hello $buyerName, your property inspection scheduled for ${updated.scheduledDate} has been cancelled. Please contact your agent to reschedule. - ScaleWealth Estate',
          ).ignore();
        }
      }

      state = state.copyWith(inspections: updatedList, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  /// Checks for scheduling conflicts for an agent or property at a given scheduled time.
  ({bool hasConflict, String? conflictReason}) checkForConflicts({
    required String propertyId,
    required DateTime scheduledTime,
    String? assignedAgentId,
    String? excludeInspectionId,
  }) {
    for (final inspection in state.inspections) {
      if (inspection.id == excludeInspectionId) continue;
      if (inspection.status == InspectionStatus.cancelled) continue;

      // Check time overlap within 60 minutes
      final diff = inspection.scheduledAt.difference(scheduledTime).abs();
      if (diff.inMinutes < 60) {
        if (inspection.propertyId == propertyId) {
          return (
            hasConflict: true,
            conflictReason: 'Property already has an inspection scheduled at ${inspection.scheduledDate} ${inspection.scheduledTime}'
          );
        }
        if (assignedAgentId != null && inspection.assignedAgentId == assignedAgentId) {
          return (
            hasConflict: true,
            conflictReason: 'Assigned agent already has an inspection scheduled at ${inspection.scheduledDate} ${inspection.scheduledTime}'
          );
        }
      }
    }
    return (hasConflict: false, conflictReason: null);
  }
}

final inspectionProvider = NotifierProvider<InspectionNotifier, InspectionState>(() {
  return InspectionNotifier();
});
