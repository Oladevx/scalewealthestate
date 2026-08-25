import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class AttendanceState {
  final AttendanceRecord? todayRecord;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final int elapsedSeconds;

  const AttendanceState({
    this.todayRecord,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.elapsedSeconds = 0,
  });

  bool get isClockedIn => todayRecord?.isClockedIn ?? false;

  AttendanceState copyWith({
    AttendanceRecord? todayRecord,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    int? elapsedSeconds,
    bool clearTodayRecord = false,
  }) {
    return AttendanceState(
      todayRecord: clearTodayRecord ? null : (todayRecord ?? this.todayRecord),
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    );
  }
}

class AttendanceNotifier extends Notifier<AttendanceState> {
  Timer? _tickerTimer;
  String? _loadedUserId;
  AttendanceState? _lastState;

  @override
  AttendanceState build() {
    final authState = ref.watch(authProvider);
    final profile = authState.profile;

    ref.onDispose(() {
      _tickerTimer?.cancel();
    });

    if (profile != null) {
      if (_loadedUserId != profile.id) {
        _loadedUserId = profile.id;
        _lastState = null;
        Future.microtask(() => loadToday());
        return const AttendanceState(isLoading: true);
      }
      return _lastState ?? const AttendanceState(isLoading: true);
    } else {
      _loadedUserId = null;
      _lastState = null;
      _tickerTimer?.cancel();
      return const AttendanceState();
    }
  }

  @override
  set state(AttendanceState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  void _startTicker(DateTime clockInAt) {
    _tickerTimer?.cancel();
    final elapsed = DateTime.now().difference(clockInAt).inSeconds;
    state = state.copyWith(elapsedSeconds: elapsed > 0 ? elapsed : 0);

    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final currentElapsed = DateTime.now().difference(clockInAt).inSeconds;
      state = state.copyWith(elapsedSeconds: currentElapsed > 0 ? currentElapsed : 0);
    });
  }

  void _stopTicker() {
    _tickerTimer?.cancel();
  }

  Future<void> loadToday() async {
    final profile = ref.read(authProvider).profile;
    if (profile == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final record = await supabaseService.getTodayAttendance(profile.id);

      if (record != null && record.isClockedIn) {
        _startTicker(record.clockInAt);
      } else {
        _stopTicker();
      }

      state = state.copyWith(
        todayRecord: record,
        isLoading: false,
        clearTodayRecord: record == null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> clockIn({
    required String workMode,
    String? propertyId,
    String? propertyName,
    double? lat,
    double? lng,
    String? locationName,
  }) async {
    final profile = ref.read(authProvider).profile;
    if (profile == null || profile.companyId == null) return false;

    state = state.copyWith(isSaving: true);
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final record = await supabaseService.clockInStaff(
        userId: profile.id,
        companyId: profile.companyId!,
        workMode: workMode,
        propertyId: propertyId,
        propertyName: propertyName,
        lat: lat,
        lng: lng,
        locationName: locationName,
      );

      _startTicker(record.clockInAt);
      state = state.copyWith(
        todayRecord: record,
        isSaving: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> clockOut({
    required String notes,
    double? lat,
    double? lng,
    String? locationName,
  }) async {
    final currentRecord = state.todayRecord;
    if (currentRecord == null) return false;

    state = state.copyWith(isSaving: true);
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final record = await supabaseService.clockOutStaff(
        attendanceId: currentRecord.id,
        notes: notes,
        lat: lat,
        lng: lng,
        locationName: locationName,
      );

      _stopTicker();
      state = state.copyWith(
        todayRecord: record,
        isSaving: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }
}

final attendanceProvider = NotifierProvider<AttendanceNotifier, AttendanceState>(() {
  return AttendanceNotifier();
});

/// Family provider fetching agency-wide attendance records for a chosen calendar date.
final companyAttendanceForDateProvider = FutureProvider.family<List<AttendanceRecord>, DateTime>((ref, date) async {
  final authState = ref.watch(authProvider);
  final companyId = authState.profile?.companyId;
  if (companyId == null) return [];

  final supabaseService = ref.watch(supabaseServiceProvider);
  return supabaseService.getCompanyAttendanceForDate(companyId, date);
});

/// Family provider fetching a staff member's past timesheets/attendance records.
final staffAttendanceHistoryProvider = FutureProvider.family<List<AttendanceRecord>, String>((ref, staffId) async {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return supabaseService.getStaffAttendanceHistory(staffId);
});

/// Provider fetching all company staff members (marketers, managers, admins).
final companyStaffListProvider = FutureProvider<List<Profile>>((ref) async {
  final authState = ref.watch(authProvider);
  final companyId = authState.profile?.companyId;
  if (companyId == null) return [];

  final supabaseService = ref.watch(supabaseServiceProvider);
  return supabaseService.getCompanyStaff(companyId);
});

