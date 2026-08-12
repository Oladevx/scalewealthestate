import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/models.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/providers/lead_provider.dart';
import 'package:scalewealthestate/providers/property_provider.dart';
import 'package:scalewealthestate/providers/task_provider.dart';
import 'package:scalewealthestate/widgets/breadcrumbs.dart';
import 'package:scalewealthestate/widgets/empty_state.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  TaskStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskProvider);
    final properties = ref.watch(propertyProvider).properties;
    final leads = ref.watch(leadProvider).leads;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endOfWeek = today.add(const Duration(days: 7));

    final filtered = taskState.tasks.where((t) {
      if (_statusFilter != null && t.status != _statusFilter) return false;
      return true;
    }).toList();

    // Grouping
    final overdue = <AgentTask>[];
    final dueToday = <AgentTask>[];
    final dueThisWeek = <AgentTask>[];
    final dueLater = <AgentTask>[];

    for (final task in filtered) {
      if (task.status == TaskStatus.completed) {
        dueLater.add(task);
        continue;
      }
      if (task.dueDate == null) {
        dueLater.add(task);
        continue;
      }
      final due = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
      if (due.isBefore(today)) {
        overdue.add(task);
      } else if (due.isAtSameMomentAs(today)) {
        dueToday.add(task);
      } else if (due.isBefore(endOfWeek)) {
        dueThisWeek.add(task);
      } else {
        dueLater.add(task);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('My Productivity Tasks', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task_rounded),
            onPressed: () => _showCreateTaskDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Breadcrumbs(),
            const SizedBox(height: 12),

            // Status filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All Tasks'),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...TaskStatus.values.map((st) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(st.label),
                          selected: _statusFilter == st,
                          onSelected: (sel) => setState(() => _statusFilter = sel ? st : null),
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (taskState.isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (filtered.isEmpty)
              EmptyState(
                icon: Icons.task_alt_outlined,
                title: 'No Tasks Found',
                description: 'You are all caught up! Create a new task or enjoy your day.',
                actionLabel: 'Create Task',
                onActionPressed: () => _showCreateTaskDialog(context),
              )
            else ...[
              if (overdue.isNotEmpty) _buildTaskGroup('Overdue', overdue, AppColors.error, properties, leads),
              if (dueToday.isNotEmpty) _buildTaskGroup('Due Today', dueToday, AppColors.accent, properties, leads),
              if (dueThisWeek.isNotEmpty) _buildTaskGroup('Due This Week', dueThisWeek, Colors.orange, properties, leads),
              if (dueLater.isNotEmpty) _buildTaskGroup('Later / Completed', dueLater, AppColors.textSecondary, properties, leads),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTaskGroup(
    String title,
    List<AgentTask> tasks,
    Color headerColor,
    List<Property> properties,
    List<Lead> leads,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 4, height: 16, color: headerColor),
            const SizedBox(width: 8),
            Text(
              '$title (${tasks.length})',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: headerColor),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tasks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final task = tasks[index];
            final property = properties.cast<Property?>().firstWhere((p) => p?.id == task.propertyId, orElse: () => null);
            final lead = leads.cast<Lead?>().firstWhere((l) => l?.id == task.leadId, orElse: () => null);

            return Dismissible(
              key: Key(task.id),
              direction: DismissDirection.startToEnd,
              background: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 20),
                decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.check_rounded, color: Colors.white),
              ),
              onDismissed: (_) {
                ref.read(taskProvider.notifier).completeTask(task.id);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: task.status == TaskStatus.completed,
                      activeColor: AppColors.success,
                      onChanged: (val) {
                        if (val == true) {
                          ref.read(taskProvider.notifier).completeTask(task.id);
                        } else {
                          ref.read(taskProvider.notifier).updateTask(id: task.id, status: TaskStatus.pending);
                        }
                      },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    decoration: task.status == TaskStatus.completed ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ),
                              _buildPriorityBadge(task.priority),
                            ],
                          ),
                          if (task.description != null && task.description!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(task.description!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (task.dueDate != null) ...[
                                const Icon(Icons.event_outlined, size: 12, color: AppColors.textTertiary),
                                const SizedBox(width: 4),
                                Text(DateFormat('MMM d, HH:mm').format(task.dueDate!), style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                                const SizedBox(width: 12),
                              ],
                              if (lead != null) ...[
                                const Icon(Icons.person_outline, size: 12, color: AppColors.textTertiary),
                                const SizedBox(width: 4),
                                Text(lead.buyerName, style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                                const SizedBox(width: 12),
                              ],
                              if (property != null) ...[
                                const Icon(Icons.home_work_outlined, size: 12, color: AppColors.textTertiary),
                                const SizedBox(width: 4),
                                Text(property.title, style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPriorityBadge(TaskPriority priority) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: priority.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        priority.label.toUpperCase(),
        style: TextStyle(color: priority.color, fontSize: 8, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showCreateTaskDialog(BuildContext context) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    TaskPriority priority = TaskPriority.medium;
    DateTime? dueDate = DateTime.now().add(const Duration(hours: 4));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Create Agent Task', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Task Title', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TaskPriority>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority', border: OutlineInputBorder()),
                  items: TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
                  onChanged: (val) => setDialogState(() => priority = val ?? TaskPriority.medium),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
              onPressed: () async {
                final title = titleController.text.trim();
                final user = ref.read(authProvider).profile;
                if (title.isNotEmpty && user != null) {
                  Navigator.pop(ctx);
                  await ref.read(taskProvider.notifier).createTask(
                        title: title,
                        description: descController.text.trim(),
                        assignedTo: user.id,
                        priority: priority,
                        dueDate: dueDate,
                      );
                }
              },
              child: const Text('Create Task'),
            ),
          ],
        ),
      ),
    );
  }
}
