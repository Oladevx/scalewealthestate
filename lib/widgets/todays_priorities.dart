import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/providers/inspection_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/task_provider.dart';

class TodaysPrioritiesWidget extends ConsumerWidget {
  const TodaysPrioritiesWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(taskProvider).tasks;
    final inspections = ref.watch(inspectionProvider).inspections;
    final leads = ref.watch(leadProvider).leads;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 1. Pending / Overdue Tasks
    final priorityTasks = tasks.where((t) {
      if (t.status == TaskStatus.completed) return false;
      if (t.dueDate == null) return true;
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      return due.isBefore(today.add(const Duration(days: 1)));
    }).toList();

    // 2. Today's Inspections
    final todayInspections = inspections.where((i) {
      final d = i.scheduledAt;
      return d.year == today.year && d.month == today.month && d.day == today.day && i.status != InspectionStatus.cancelled;
    }).toList();

    // 3. High SLA Leads
    final slaLeads = leads.where((l) => l.stage == LeadStage.newLead || l.calculatedIntentScore == 'Hot' || l.numericIntentScore >= 10).take(3).toList();

    final totalCount = priorityTasks.length + todayInspections.length + slaLeads.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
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
                  const Icon(Icons.bolt_rounded, color: Colors.amber, size: 22),
                  const SizedBox(width: 8),
                  Text("Today's Priorities", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Text('$totalCount Action Items', style: const TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (totalCount == 0)
            const Text('🎉 No urgent priority items for today! Great job.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
          else ...[
            // Today's Inspections
            ...todayInspections.take(2).map((ins) => _buildPriorityRow(
                  icon: Icons.calendar_today_rounded,
                  color: Colors.blue,
                  title: 'Site Visit: ${ins.scheduledTime}',
                  subtitle: 'Scheduled property inspection',
                )),

            // Pending Priority Tasks
            ...priorityTasks.take(3).map((task) => _buildPriorityRow(
                  icon: Icons.task_alt_rounded,
                  color: task.priority.color,
                  title: task.title,
                  subtitle: task.dueDate != null ? 'Due: ${DateFormat('HH:mm').format(task.dueDate!)}' : 'Pending Task',
                )),

            // High Intent / SLA Leads
            ...slaLeads.map((lead) => _buildPriorityRow(
                  icon: Icons.local_fire_department_rounded,
                  color: Colors.deepOrange,
                  title: 'Follow up: ${lead.buyerName}',
                  subtitle: '${lead.calculatedIntentScore} Intent (${lead.numericIntentScore} pts)',
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildPriorityRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
