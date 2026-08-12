import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/lead_activity.dart';

class LeadActivityTimeline extends StatelessWidget {
  final List<LeadActivity> activities;
  final ValueChanged<String>? onAddNote;

  const LeadActivityTimeline({
    super.key,
    required this.activities,
    this.onAddNote,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<LeadActivity>.from(activities)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Add Note Action Bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Activity Timeline (${activities.length})',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: const Icon(Icons.add_comment_outlined, size: 16),
              label: const Text('Add Note', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              onPressed: () => _showAddNoteDialog(context),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (sorted.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.history_outlined, size: 36, color: AppColors.textTertiary),
                const SizedBox(height: 8),
                Text(
                  'No activity recorded yet.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final activity = sorted[index];
              final isLast = index == sorted.length - 1;
              final config = _getActivityConfig(activity.activityType);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Timeline Indicator Column
                  Column(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: config.color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(color: config.color.withValues(alpha: 0.4), width: 1.5),
                        ),
                        child: Icon(config.icon, size: 16, color: config.color),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 48,
                          color: AppColors.border,
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // Activity Content Card
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  config.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: config.color,
                                  ),
                                ),
                                Text(
                                  DateFormat('MMM d, h:mm a').format(activity.createdAt),
                                  style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activity.description,
                              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                            ),
                            if (activity.performedBy != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'By: ${activity.performedBy}',
                                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }

  void _showAddNoteDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Lead Note', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter notes about conversation, meeting, or agreement...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                onAddNote?.call(controller.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save Note'),
          ),
        ],
      ),
    );
  }

  _ActivityConfig _getActivityConfig(String type) {
    switch (type.toLowerCase()) {
      case 'call':
        return _ActivityConfig(title: 'Phone Call', icon: Icons.phone_rounded, color: Colors.blue);
      case 'whatsapp':
        return _ActivityConfig(title: 'WhatsApp Message', icon: Icons.chat_rounded, color: Colors.green);
      case 'email':
        return _ActivityConfig(title: 'Email Sent', icon: Icons.email_rounded, color: Colors.amber.shade700);
      case 'stage_change':
        return _ActivityConfig(title: 'Stage Progression', icon: Icons.sync_alt_rounded, color: Colors.orange);
      case 'inspection':
        return _ActivityConfig(title: 'Property Inspection', icon: Icons.calendar_month_rounded, color: Colors.teal);
      case 'document':
        return _ActivityConfig(title: 'Document Generated', icon: Icons.description_rounded, color: Colors.indigo);
      case 'note':
      default:
        return _ActivityConfig(title: 'Agent Note', icon: Icons.edit_note_rounded, color: Colors.purple);
    }
  }
}

class _ActivityConfig {
  final String title;
  final IconData icon;
  final Color color;
  const _ActivityConfig({required this.title, required this.icon, required this.color});
}
