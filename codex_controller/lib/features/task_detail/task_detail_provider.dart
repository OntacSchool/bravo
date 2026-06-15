import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/codex_task.dart';
import '../../core/models/task_event.dart';
import '../../core/repositories/task_repository.dart';

class TaskDetailState {
  const TaskDetailState({
    this.task,
    this.eventLog = const [],
    this.isLoading = false,
    this.isSubmittingDecision = false,
    this.streamConnected = false,
    this.error,
  });

  final CodexTask? task;
  final List<TaskEvent> eventLog;
  final bool isLoading;
  final bool isSubmittingDecision;
  final bool streamConnected;
  final String? error;

  TaskDetailState copyWith({
    CodexTask? task,
    List<TaskEvent>? eventLog,
    bool? isLoading,
    bool? isSubmittingDecision,
    bool? streamConnected,
    String? error,
  }) =>
      TaskDetailState(
        task: task ?? this.task,
        eventLog: eventLog ?? this.eventLog,
        isLoading: isLoading ?? this.isLoading,
        isSubmittingDecision: isSubmittingDecision ?? this.isSubmittingDecision,
        streamConnected: streamConnected ?? this.streamConnected,
        error: error,
      );
}

class TaskDetailNotifier extends FamilyNotifier<TaskDetailState, String> {
  StreamSubscription<TaskEvent>? _sub;

  @override
  TaskDetailState build(String taskId) {
    ref.onDispose(() => _sub?.cancel());
    _load(taskId);
    return const TaskDetailState(isLoading: true);
  }

  Future<void> _load(String taskId) async {
    try {
      final task =
          await ref.read(taskRepositoryProvider).getTask(taskId);
      state = state.copyWith(task: task, isLoading: false);
      if (!task.status.isTerminal) {
        _startStream(taskId);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: '작업을 불러오지 못했습니다: $e',
      );
    }
  }

  void _startStream(String taskId) {
    _sub?.cancel();
    state = state.copyWith(streamConnected: true);

    _sub = ref
        .read(taskRepositoryProvider)
        .observeTaskEvents(taskId)
        .listen(
          (event) {
            state = state.copyWith(
              eventLog: [...state.eventLog, event],
            );
            if (event.type == EventType.statusChange ||
                event.type == EventType.approvalRequired) {
              _refreshTask(taskId);
            }
          },
          onError: (_) => state = state.copyWith(streamConnected: false),
          onDone: () => state = state.copyWith(streamConnected: false),
        );
  }

  Future<void> _refreshTask(String taskId) async {
    try {
      final task = await ref.read(taskRepositoryProvider).getTask(taskId);
      state = state.copyWith(task: task);
      if (task.status.isTerminal) {
        _sub?.cancel();
        state = state.copyWith(streamConnected: false);
      }
    } catch (_) {}
  }

  Future<bool> submitDecision({
    required bool approved,
    String? comment,
  }) async {
    final taskId = state.task?.id;
    if (taskId == null) return false;

    state = state.copyWith(isSubmittingDecision: true, error: null);
    try {
      final updated = await ref.read(taskRepositoryProvider).submitDecision(
            taskId: taskId,
            approved: approved,
            comment: comment,
          );
      state = state.copyWith(
        task: updated,
        isSubmittingDecision: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmittingDecision: false,
        error: '결정 제출에 실패했습니다: $e',
      );
      return false;
    }
  }

  Future<void> cancelTask() async {
    final taskId = state.task?.id;
    if (taskId == null) return;
    try {
      final updated =
          await ref.read(taskRepositoryProvider).cancelTask(taskId);
      _sub?.cancel();
      state = state.copyWith(task: updated, streamConnected: false);
    } catch (e) {
      state = state.copyWith(error: '작업 취소에 실패했습니다: $e');
    }
  }
}

final taskDetailProvider =
    NotifierProviderFamily<TaskDetailNotifier, TaskDetailState, String>(
  TaskDetailNotifier.new,
);
