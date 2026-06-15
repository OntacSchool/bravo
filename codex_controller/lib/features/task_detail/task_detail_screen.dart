import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/models/codex_task.dart';
import '../../core/models/file_change.dart';
import '../../core/models/task_event.dart';
import 'task_detail_provider.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(taskDetailProvider(taskId));
    final theme = Theme.of(context);

    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (state.task == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(state.error ?? '작업을 찾을 수 없습니다'),
        ),
      );
    }

    final task = state.task!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          task.instructions,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (state.streamConnected)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: const SizedBox(
                  width: 8,
                  height: 8,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                label: const Text('실시간'),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Status header
          _StatusHeader(task: task),

          // Awaiting approval panel
          if (task.status == TaskStatus.awaitingApproval)
            _ApprovalPanel(taskId: taskId),

          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(icon: Icon(Icons.list_alt), text: '이벤트 로그'),
                      Tab(icon: Icon(Icons.edit_document), text: '변경 파일'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _EventLogTab(events: state.eventLog),
                        _FileChangesTab(task: task),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Error bar
          if (state.error != null)
            Container(
              width: double.infinity,
              color: theme.colorScheme.errorContainer,
              padding: const EdgeInsets.all(12),
              child: Text(
                state.error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),

          // Cancel button
          if (task.status.isActive)
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () => _confirmCancel(context, ref),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('작업 취소'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('작업 취소'),
        content: const Text('진행 중인 작업을 취소하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('아니오'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('취소'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(taskDetailProvider(taskId).notifier).cancelTask();
    }
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.task});

  final CodexTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, icon) = switch (task.status) {
      TaskStatus.queued => (Colors.grey, Icons.schedule),
      TaskStatus.running => (theme.colorScheme.primary, Icons.play_arrow),
      TaskStatus.awaitingApproval => (Colors.orange, Icons.pending_actions),
      TaskStatus.completed => (Colors.green, Icons.check_circle),
      TaskStatus.failed => (theme.colorScheme.error, Icons.error),
      TaskStatus.cancelled => (Colors.grey, Icons.cancel),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                task.status.label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (task.status == TaskStatus.running && task.progress != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: task.progress,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text(
              '${((task.progress ?? 0) * 100).toInt()}% 완료',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _ApprovalPanel extends ConsumerWidget {
  const _ApprovalPanel({required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(taskDetailProvider(taskId));
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.orange.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pending_actions, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                '승인이 필요합니다',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.orange.shade800,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isSubmittingDecision
                      ? null
                      : () => _submitDecision(context, ref, false),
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
                  onPressed: state.isSubmittingDecision
                      ? null
                      : () => context.push('/tasks/$taskId/review'),
                  icon: const Icon(Icons.code),
                  label: const Text('코드 검토'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: state.isSubmittingDecision
                  ? null
                  : () => _submitDecision(context, ref, true),
              icon: state.isSubmittingDecision
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check),
              label: const Text('바로 승인'),
              style: FilledButton.styleFrom(backgroundColor: Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitDecision(
    BuildContext context,
    WidgetRef ref,
    bool approved,
  ) async {
    String? comment;
    if (!approved) {
      comment = await _showRejectDialog(context);
      if (comment == null) return; // cancelled
    }
    await ref
        .read(taskDetailProvider(taskId).notifier)
        .submitDecision(approved: approved, comment: comment);
  }

  Future<String?> _showRejectDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('거절 이유'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: '거절 이유를 입력하세요 (선택)'),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('거절'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return result;
  }
}

class _EventLogTab extends StatefulWidget {
  const _EventLogTab({required this.events});

  final List<TaskEvent> events;

  @override
  State<_EventLogTab> createState() => _EventLogTabState();
}

class _EventLogTabState extends State<_EventLogTab> {
  final _scrollCtrl = ScrollController();

  @override
  void didUpdateWidget(_EventLogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.events.length != oldWidget.events.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty) {
      return const Center(child: Text('이벤트를 기다리는 중...'));
    }

    return Container(
      color: const Color(0xFF1E1E1E),
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(12),
        itemCount: widget.events.length,
        itemBuilder: (_, i) {
          final event = widget.events[i];
          final timeStr =
              DateFormat('HH:mm:ss').format(event.timestamp.toLocal());
          final color = switch (event.type) {
            EventType.error => Colors.red.shade300,
            EventType.statusChange => Colors.blue.shade300,
            EventType.approvalRequired => Colors.orange.shade300,
            _ => Colors.grey.shade300,
          };

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
                children: [
                  TextSpan(
                    text: '$timeStr  ',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  TextSpan(text: event.message, style: TextStyle(color: color)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FileChangesTab extends StatelessWidget {
  const _FileChangesTab({required this.task});

  final CodexTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (task.fileChanges.isEmpty) {
      return const Center(child: Text('변경된 파일이 없습니다'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: task.fileChanges.length,
      itemBuilder: (_, i) {
        final fc = task.fileChanges[i];
        final (icon, color) = switch (fc.changeType) {
          ChangeType.added => (Icons.add_circle_outline, Colors.green),
          ChangeType.modified => (Icons.edit_outlined, Colors.blue),
          ChangeType.deleted => (Icons.remove_circle_outline, Colors.red),
        };

        return ListTile(
          leading: Icon(icon, color: color, size: 20),
          title: Text(
            fc.filename,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
          subtitle: Text(fc.path,
              style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
          trailing: Text(
            '+${fc.linesAdded} -${fc.linesRemoved}',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}
