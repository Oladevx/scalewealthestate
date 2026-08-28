import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/attendance_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/services/offline_sync_service.dart';

class StaffClockInCard extends ConsumerStatefulWidget {
  const StaffClockInCard({super.key});

  @override
  ConsumerState<StaffClockInCard> createState() => _StaffClockInCardState();
}

class _StaffClockInCardState extends ConsumerState<StaffClockInCard> {
  String _selectedWorkMode = 'office'; // 'office', 'field', 'remote'
  Property? _selectedProperty;

  String _formatStopwatch(int totalSeconds) {
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Future<void> _handleClockIn() async {
    final payload = {
      'workMode': _selectedWorkMode,
      'propertyId': _selectedWorkMode == 'field' ? _selectedProperty?.id : null,
      'propertyName': _selectedWorkMode == 'field' ? _selectedProperty?.title : null,
      'lat': 6.4531,
      'lng': 3.5829,
      'locationName': _selectedWorkMode == 'field'
          ? (_selectedProperty?.location ?? 'Estate Inspection Site')
          : (_selectedWorkMode == 'remote' ? 'Remote Workplace' : 'ScaleWealth Agency HQ'),
    };

    final success = await ref.read(attendanceProvider.notifier).clockIn(
          workMode: payload['workMode'] as String,
          propertyId: payload['propertyId'] as String?,
          propertyName: payload['propertyName'] as String?,
          lat: payload['lat'] as double?,
          lng: payload['lng'] as double?,
          locationName: payload['locationName'] as String?,
        );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🟢 Clocked in successfully! Have a productive shift.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        // Enqueue offline action
        await OfflineSyncService.enqueueAction(actionType: 'clock_in', payload: payload);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📡 Offline Mode: Shift queued locally and will auto-sync once connected.'),
            backgroundColor: Color(0xFF0284C7),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showClockOutModal() async {
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.assignment_turned_in_rounded, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'End Shift & Submit Summary',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                              ),
                              const Text('Mandatory Daily Accomplishments', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text(
                    'What did you accomplish today? (Required for timesheet approval)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: notesController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'e.g. Conducted 2 client inspections at Graceland Estate, made 15 follow-up calls, closed 1 land reservation.',
                      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textTertiary),
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 10) {
                        return 'Please provide at least 10 characters detailing your accomplishments.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState?.validate() ?? false) {
                          Navigator.pop(ctx, true);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text('Clock Out & Complete Shift', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      final success = await ref.read(attendanceProvider.notifier).clockOut(
            notes: notesController.text.trim(),
            lat: 6.4531,
            lng: 3.5829,
          );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🔴 Clocked out successfully. Daily summary recorded!'),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          final err = ref.read(attendanceProvider).errorMessage ?? 'Failed to clock out';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceProvider);
    final properties = ref.watch(propertyProvider).properties;
    final record = attendanceState.todayRecord;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: attendanceState.isClockedIn ? const Color(0xFF10B981).withValues(alpha: 0.4) : AppColors.border,
          width: attendanceState.isClockedIn ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: attendanceState.isClockedIn
                ? const Color(0xFF10B981).withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: attendanceState.isClockedIn
                          ? const Color(0xFF10B981).withValues(alpha: 0.15)
                          : AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      attendanceState.isClockedIn ? Icons.timer_outlined : Icons.fingerprint_rounded,
                      color: attendanceState.isClockedIn ? const Color(0xFF10B981) : AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STAFF DUTY & ATTENDANCE',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.textPrimary, letterSpacing: 0.5),
                      ),
                      Text(
                        DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              if (attendanceState.isClockedIn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'ON DUTY',
                        style: TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.w900, fontSize: 10.5),
                      ),
                    ],
                  ),
                )
              else if (record != null && !record.isClockedIn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'SHIFT COMPLETED',
                    style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 10.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // ── BODY STATES ──
          if (attendanceState.isClockedIn) ...[
            // ── ACTIVE SHIFT STATE (STOPWATCH) ──
            Center(
              child: Column(
                children: [
                  Text(
                    _formatStopwatch(attendanceState.elapsedSeconds),
                    style: GoogleFonts.spaceMono(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Clocked in at ${record?.formattedClockIn ?? '--:--'} • ${record?.workModeLabel ?? 'Office'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  if (record?.isLate == true) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                      ),
                      child: const Text(
                        '⏰ Clocked In After 9:00 AM (Marked Late)',
                        style: TextStyle(color: AppColors.warningDark, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: attendanceState.isSaving ? null : _showClockOutModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                icon: attendanceState.isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Clock Out & Submit Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          ] else if (record != null && !record.isClockedIn) ...[
            // ── SHIFT COMPLETED STATE ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Today\'s Logged Duration:', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      Text(
                        record.durationFormatted,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Shift Timing:', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      Text(
                        '${record.formattedClockIn} – ${record.formattedClockOut}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  if (record.notes != null && record.notes!.isNotEmpty) ...[
                    const Divider(height: 18),
                    const Text('Daily Accomplishments:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      record.notes!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            // ── PRE-CLOCK IN SELECTOR ──
            const Text(
              'Select Today\'s Work Mode:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildModeChip('office', '🏢 Office', _selectedWorkMode == 'office'),
                const SizedBox(width: 8),
                _buildModeChip('field', '🚗 Field / Inspection', _selectedWorkMode == 'field'),
                const SizedBox(width: 8),
                _buildModeChip('remote', '💻 Remote', _selectedWorkMode == 'remote'),
              ],
            ),
            if (_selectedWorkMode == 'field') ...[
              const SizedBox(height: 14),
              const Text('Assigned Estate / Property:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              DropdownButtonFormField<Property>(
                value: _selectedProperty,
                isExpanded: true,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.border)),
                  hintText: 'Select Estate for Site Inspection',
                ),
                items: properties.map((p) {
                  return DropdownMenuItem(
                    value: p,
                    child: Text(p.title, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() => _selectedProperty = val);
                },
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: attendanceState.isSaving ? null : _handleClockIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                icon: attendanceState.isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.fingerprint_rounded, size: 20),
                label: const Text('Clock In for Duty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModeChip(String key, String label, bool isSelected) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedWorkMode = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
