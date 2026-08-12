import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/models.dart';

class TimelineEntry {
  final DateTime timestamp;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String? performedBy;

  TimelineEntry({
    required this.timestamp,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.performedBy,
  });
}

class CommunicationTimeline extends StatelessWidget {
  final List<LeadActivity> activities;
  final List<Inspection> inspections;
  final List<DocumentRecord> documents;

  const CommunicationTimeline({
    super.key,
    this.activities = const [],
    this.inspections = const [],
    this.documents = const [],
  });

  List<TimelineEntry> _getUnifiedEntries() {
    final List<TimelineEntry> entries = [];

    // 1. Add Activities
    for (final act in activities) {
      IconData icon = Icons.note_alt_outlined;
      Color color = AppColors.accent;

      switch (act.activityType.toLowerCase()) {
        case 'call':
          icon = Icons.phone_outlined;
          color = Colors.green;
          break;
        case 'whatsapp':
          icon = Icons.chat_bubble_outline_rounded;
          color = const Color(0xFF25D366);
          break;
        case 'email':
          icon = Icons.mail_outline_rounded;
          color = Colors.blue;
          break;
        case 'stage_change':
          icon = Icons.alt_route_rounded;
          color = Colors.purple;
          break;
        case 'document':
          icon = Icons.description_outlined;
          color = Colors.orange;
          break;
      }

      entries.add(TimelineEntry(
        timestamp: act.createdAt,
        title: act.activityType.replaceAll('_', ' ').toUpperCase(),
        description: act.description,
        icon: icon,
        color: color,
        performedBy: act.performedBy,
      ));
    }

    // 2. Add Inspections
    for (final ins in inspections) {
      entries.add(TimelineEntry(
        timestamp: ins.scheduledAt,
        title: 'INSPECTION (${ins.status.name.toUpperCase()})',
        description: 'Site visit scheduled for ${ins.scheduledDate} ${ins.scheduledTime}',
        icon: Icons.calendar_today_outlined,
        color: Colors.amber.shade800,
      ));
    }

    // 3. Add Documents
    for (final doc in documents) {
      entries.add(TimelineEntry(
        timestamp: doc.createdAt,
        title: 'DOCUMENT GENERATED',
        description: 'Generated ${doc.type.label}: ${doc.title}',
        icon: Icons.file_present_outlined,
        color: Colors.teal,
        performedBy: doc.createdBy,
      ));
    }

    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final entries = _getUnifiedEntries();

    if (entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No communication history recorded yet.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: entry.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(entry.icon, color: entry.color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: entry.color,
                          ),
                        ),
                        Text(
                          DateFormat('MMM d, HH:mm').format(entry.timestamp),
                          style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.description,
                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                    ),
                    if (entry.performedBy != null && entry.performedBy!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'By: ${entry.performedBy}',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
