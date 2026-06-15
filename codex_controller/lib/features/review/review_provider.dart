import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/repositories/task_repository.dart';
import '../task_detail/task_detail_provider.dart';

class ReviewState {
  const ReviewState({
    this.currentFileIndex = 0,
    this.comment = '',
    this.isSubmitting = false,
    this.error,
  });

  final int currentFileIndex;
  final String comment;
  final bool isSubmitting;
  final String? error;

  ReviewState copyWith({
    int? currentFileIndex,
    String? comment,
    bool? isSubmitting,
    String? error,
  }) =>
      ReviewState(
        currentFileIndex: currentFileIndex ?? this.currentFileIndex,
        comment: comment ?? this.comment,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        error: error,
      );
}

class ReviewNotifier extends FamilyNotifier<ReviewState, String> {
  @override
  ReviewState build(String taskId) => const ReviewState();

  void goToFile(int index) {
    final task = ref.read(taskDetailProvider(arg)).task;
    if (task == null) return;
    if (index < 0 || index >= task.fileChanges.length) return;
    state = state.copyWith(currentFileIndex: index);
  }

  void setComment(String comment) => state = state.copyWith(comment: comment);

  Future<bool> submitDecision({required bool approved}) async {
    state = state.copyWith(isSubmitting: true, error: null);
    try {
      await ref.read(taskRepositoryProvider).submitDecision(
            taskId: arg,
            approved: approved,
            comment: state.comment.isEmpty ? null : state.comment,
          );
      state = state.copyWith(isSubmitting: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: '결정 제출에 실패했습니다: $e',
      );
      return false;
    }
  }
}

final reviewProvider =
    NotifierProviderFamily<ReviewNotifier, ReviewState, String>(
  ReviewNotifier.new,
);
