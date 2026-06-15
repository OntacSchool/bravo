import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/codex_task.dart';
import '../../core/repositories/task_repository.dart';

class TaskListNotifier extends AsyncNotifier<List<CodexTask>> {
  Timer? _pollTimer;

  @override
  Future<List<CodexTask>> build() async {
    ref.onDispose(() => _pollTimer?.cancel());
    _startPolling();
    return _fetchTasks();
  }

  Future<List<CodexTask>> _fetchTasks() =>
      ref.read(taskRepositoryProvider).listTasks();

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetchTasks);
  }
}

final taskListProvider =
    AsyncNotifierProvider<TaskListNotifier, List<CodexTask>>(
  TaskListNotifier.new,
);
