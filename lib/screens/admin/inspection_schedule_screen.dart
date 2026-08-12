import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/inspection_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';
import 'package:scalewealthestate/widgets/empty_state.dart';
import 'package:scalewealthestate/widgets/inspection_calendar.dart';

class InspectionScheduleScreen extends ConsumerStatefulWidget {
  const InspectionScheduleScreen({super.key});

  @override
  ConsumerState<InspectionScheduleScreen> createState() => _InspectionScheduleScreenState();
}

class _InspectionScheduleScreenState extends ConsumerState<InspectionScheduleScreen> {
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final inspectionState = ref.watch(inspectionProvider);
    final properties = ref.watch(propertyProvider).properties;
    final leads = ref.watch(leadProvider).leads;

    final selectedDayInspections = inspectionState.inspections.where((i) {
      final date = i.scheduledAt;
      return date.year == _selectedDay.year &&
          date.month == _selectedDay.month &&
          date.day == _selectedDay.day;
    }).toList();

    selectedDayInspections.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Inspection Calendar & Schedule', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Breadcrumbs(),
            const SizedBox(height: 12),

            // Top: Calendar Widget
            InspectionCalendar(
              inspections: inspectionState.inspections,
              selectedDay: _selectedDay,
              onDaySelected: (day) => setState(() => _selectedDay = day),
            ),
            const SizedBox(height: 28),

            // Bottom Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Inspections on ${DateFormat('EEE, MMM d, yyyy').format(_selectedDay)}',
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${selectedDayInspections.length} scheduled',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Bottom List
            if (inspectionState.isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (selectedDayInspections.isEmpty)
              EmptyState(
                icon: Icons.event_available_outlined,
                title: 'No inspections on this date',
                description: 'Select another date on the calendar to view scheduled property site visits.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: selectedDayInspections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final inspection = selectedDayInspections[index];
                  final property = properties.cast<Property?>().firstWhere(
                        (p) => p?.id == inspection.propertyId,
                        orElse: () => null,
                      );
                  final lead = leads.cast<Lead?>().firstWhere(
                        (l) => l?.id == inspection.leadId,
                        orElse: () => null,
                      );

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded, size: 16, color: AppColors.accent),
                                const SizedBox(width: 6),
                                Text(
                                  inspection.scheduledTime.isNotEmpty
                                      ? inspection.scheduledTime
                                      : DateFormat('HH:mm').format(inspection.scheduledAt),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ],
                            ),
                            _buildStatusBadge(inspection.status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          property?.title ?? 'Property Inspection',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text('Buyer: ${lead?.buyerName ?? 'Client'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                        if (inspection.notes != null && inspection.notes!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Notes: ${inspection.notes}', style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
                        ],
                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Action Buttons: Confirm, Complete, Cancel
                        Wrap(
                          spacing: 8,
                          children: [
                            if (inspection.status == InspectionStatus.pending)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                                label: const Text('Confirm', style: TextStyle(fontSize: 11)),
                                onPressed: () => _updateInspectionStatus(context, inspection, InspectionStatus.confirmed),
                              ),
                            if (inspection.status == InspectionStatus.confirmed)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accent,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                icon: const Icon(Icons.task_alt_rounded, size: 14),
                                label: const Text('Complete', style: TextStyle(fontSize: 11)),
                                onPressed: () => _updateInspectionStatus(context, inspection, InspectionStatus.completed),
                              ),
                            if (inspection.status != InspectionStatus.cancelled && inspection.status != InspectionStatus.completed)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                icon: const Icon(Icons.cancel_outlined, size: 14),
                                label: const Text('Cancel', style: TextStyle(fontSize: 11)),
                                onPressed: () => _updateInspectionStatus(context, inspection, InspectionStatus.cancelled),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(InspectionStatus status) {
    Color color;
    switch (status) {
      case InspectionStatus.pending:
        color = Colors.blue;
        break;
      case InspectionStatus.confirmed:
        color = AppColors.success;
        break;
      case InspectionStatus.completed:
        color = Colors.grey;
        break;
      case InspectionStatus.cancelled:
        color = AppColors.error;
        break;
      case InspectionStatus.noShow:
        color = Colors.orange;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Future<void> _updateInspectionStatus(BuildContext context, Inspection inspection, InspectionStatus newStatus) async {
    if (newStatus == InspectionStatus.confirmed) {
      final conflict = ref.read(inspectionProvider.notifier).checkForConflicts(
            propertyId: inspection.propertyId ?? '',
            scheduledTime: inspection.scheduledAt,
            assignedAgentId: inspection.assignedAgentId,
            excludeInspectionId: inspection.id,
          );

      if (conflict.hasConflict) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text('Schedule Conflict Detected'),
              ],
            ),
            content: Text('${conflict.conflictReason}\n\nAre you sure you want to confirm this inspection anyway?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Proceed Anyway'),
              ),
            ],
          ),
        );

        if (proceed != true) return;
      }
    }

    await ref.read(inspectionProvider.notifier).updateStatus(inspection.id, newStatus);
  }
}
