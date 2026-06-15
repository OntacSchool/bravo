import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/codex_task.dart';
import '../../core/repositories/task_repository.dart';

class NewTaskState {
  const NewTaskState({
    this.isSubmitting = false,
    this.createdTask,
    this.error,
  });

  final bool isSubmitting;
  final CodexTask? createdTask;
  final String? error;

  NewTaskState copyWith({
    bool? isSubmitting,
    CodexTask? createdTask,
    String? error,
  }) =>
      NewTaskState(
        isSubmitting: isSubmitting ?? this.isSubmitting,
        createdTask: createdTask ?? this.createdTask,
        error: error,
      );
}

class NewTaskNotifier extends Notifier<NewTaskState> {
  @override
  NewTaskState build() => const NewTaskState();

  Future<bool> submit({
    required String instructions,
    String? repository,
    String? branch,
    required String environment,
  }) async {
    state = state.copyWith(isSubmitting: true, error: null);
    try {
      final task = await ref.read(taskRepositoryProvider).createTask(
            CreateTaskRequest(
              instructions: instructions,
              repository: repository?.isEmpty == true ? null : repository,
              branch: branch?.isEmpty == true ? null : branch,
              environment: environment,
            ),
          );
      state = state.copyWith(isSubmitting: false, createdTask: task);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: '작업 생성에 실패했습니다: ${e.toString()}',
      );
      return false;
    }
  }
}

final newTaskProvider = NotifierProvider<NewTaskNotifier, NewTaskState>(
  NewTaskNotifier.new,
);
