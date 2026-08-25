import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scalewealthestate/core/enums/enums.dart';
import 'package:scalewealthestate/models/task.dart';
import 'package:scalewealthestate/providers/auth_provider.dart';
import 'package:scalewealthestate/services/supabase_service.dart';

class TaskState {
  final List<AgentTask> tasks;
  final bool isLoading;
  final String? errorMessage;

  const TaskState({
    this.tasks = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  TaskState copyWith({
    List<AgentTask>? tasks,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class TaskNotifier extends Notifier<TaskState> {
  late final SupabaseService _supabaseService;
  String? _loadedUserId;
  TaskState? _lastState;

  @override
  TaskState build() {
    _supabaseService = ref.watch(supabaseServiceProvider);

    final profile = ref.watch(authProvider).profile;
    if (profile == null) {
      _loadedUserId = null;
      _lastState = null;
      return const TaskState();
    }
    if (_loadedUserId != profile.id) {
      _loadedUserId = profile.id;
      _lastState = null;
      Future.microtask(() => loadTasks(profile.id));
      return const TaskState(isLoading: true);
    }
    return _lastState ?? const TaskState();
  }

  @override
  set state(TaskState value) {
    _lastState = value;
    try {
      super.state = value;
    } catch (_) {
      // Provider invalidated/rebuilt mid-flight; mirror keeps latest value.
    }
  }

  Future<void> loadTasks(String userId) async {
    final companyId = ref.read(authProvider).profile?.companyId;
    if (companyId == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final list = await _supabaseService.getTasks(
        companyId: companyId,
        assignedTo: userId,
      );
      state = TaskState(tasks: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> createTask({
    required String title,
    String? description,
    required String assignedTo,
    String? leadId,
    String? propertyId,
    TaskPriority priority = TaskPriority.medium,
    DateTime? dueDate,
  }) async {
    final profile = ref.read(authProvider).profile;
    final companyId = profile?.companyId;
    if (companyId == null) return false;

    state = state.copyWith(isLoading: true);
    try {
      final payload = {
        'company_id': companyId,
        'assigned_to': assignedTo,
        'assigned_by': profile?.id,
        'lead_id': leadId,
        'property_id': propertyId,
        'title': title,
        'description': description,
        'priority': priority.value,
        'status': TaskStatus.pending.value,
        'due_date': dueDate?.toIso8601String(),
      };

      final insertedRaw = await _supabaseService.insert('tasks', payload);
      final inserted = AgentTask.fromJson(insertedRaw);

      final current = [inserted, ...state.tasks];
      state = TaskState(tasks: current, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateTask({
    required String id,
    String? title,
    String? description,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? dueDate,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      final payload = {
        'title': ?title,
        'description': ?description,
        if (priority != null) 'priority': priority.value,
        if (status != null) 'status': status.value,
        if (dueDate != null) 'due_date': dueDate.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final updatedRaw = await _supabaseService.update('tasks', id, payload);
      final updated = AgentTask.fromJson(updatedRaw);

      final list = state.tasks.map((t) => t.id == id ? updated : t).toList();
      state = TaskState(tasks: list, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> completeTask(String id) async {
    return updateTask(id: id, status: TaskStatus.completed);
  }
}

final taskProvider = NotifierProvider<TaskNotifier, TaskState>(() {
  return TaskNotifier();
});
