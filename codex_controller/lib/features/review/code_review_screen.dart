import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/file_change.dart';
import '../task_detail/task_detail_provider.dart';
import 'diff_viewer.dart';
import 'review_provider.dart';

class CodeReviewScreen extends ConsumerWidget {
  const CodeReviewScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskState = ref.watch(taskDetailProvider(taskId));
    final reviewState = ref.watch(reviewProvider(taskId));
    final theme = Theme.of(context);

    final task = taskState.task;
    if (task == null || task.fileChanges.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('코드 검토')),
        body: const Center(child: Text('변경된 파일이 없습니다')),
      );
    }

    final files = task.fileChanges;
    final currentFile = files[reviewState.currentFileIndex];
    final totalFiles = files.length;
    final currentIndex = reviewState.currentFileIndex;

    return Scaffold(
      appBar: AppBar(
        title: const Text('코드 검토'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _FileNavigator(
            currentIndex: currentIndex,
            totalFiles: totalFiles,
            currentFileName: currentFile.filename,
            onPrev: currentIndex > 0
                ? () => ref
                    .read(reviewProvider(taskId).notifier)
                    .goToFile(currentIndex - 1)
                : null,
            onNext: currentIndex < totalFiles - 1
                ? () => ref
                    .read(reviewProvider(taskId).notifier)
                    .goToFile(currentIndex + 1)
                : null,
          ),
        ),
      ),
      body: Column(
        children: [
          // File header
          _FileHeader(fileChange: currentFile),

          // Diff content
          Expanded(
            child: SingleChildScrollView(
              child: currentFile.hunks.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('diff 데이터가 없습니다')),
                    )
                  : FileChangeSummary(fileChange: currentFile),
            ),
          ),

          // Comment box
          _CommentBox(
            onChanged: (v) =>
                ref.read(reviewProvider(taskId).notifier).setComment(v),
          ),

          // Decision buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: reviewState.isSubmitting
                        ? null
                        : () => _submit(context, ref, false),
                    icon: const Icon(Icons.close),
                    label: const Text('거절'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: reviewState.isSubmitting
                        ? null
                        : () => _submit(context, ref, true),
                    icon: reviewState.isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: const Text('승인'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (reviewState.error != null)
            Container(
              width: double.infinity,
              color: theme.colorScheme.errorContainer,
              padding: const EdgeInsets.all(8),
              child: Text(
                reviewState.error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _submit(BuildContext context, WidgetRef ref, bool approved) async {
    final success = await ref
        .read(reviewProvider(taskId).notifier)
        .submitDecision(approved: approved);
    if (success && context.mounted) {
      context.pop(); // back to task detail
    }
  }
}

class _FileNavigator extends StatelessWidget {
  const _FileNavigator({
    required this.currentIndex,
    required this.totalFiles,
    required this.currentFileName,
    this.onPrev,
    this.onNext,
  });

  final int currentIndex;
  final int totalFiles;
  final String currentFileName;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrev,
          ),
          Expanded(
            child: Center(
              child: Text(
                '${currentIndex + 1}/$totalFiles  $currentFileName',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _FileHeader extends StatelessWidget {
  const _FileHeader({required this.fileChange});

  final FileChange fileChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color) = switch (fileChange.changeType) {
      ChangeType.added => (Icons.add_circle_outline, Colors.green),
      ChangeType.modified => (Icons.edit_outlined, Colors.blue),
      ChangeType.deleted => (Icons.remove_circle_outline, Colors.red),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              fileChange.path,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '+${fileChange.linesAdded} -${fileChange.linesRemoved}',
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CommentBox extends StatelessWidget {
  const _CommentBox({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        decoration: const InputDecoration(
          hintText: '댓글 추가 (선택)...',
          isDense: true,
          border: InputBorder.none,
        ),
        maxLines: 2,
        onChanged: onChanged,
      ),
    );
  }
}
