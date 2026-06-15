import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'new_task_provider.dart';

class NewTaskScreen extends ConsumerStatefulWidget {
  const NewTaskScreen({super.key});

  @override
  ConsumerState<NewTaskScreen> createState() => _NewTaskScreenState();
}

class _NewTaskScreenState extends ConsumerState<NewTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _instructionsCtrl = TextEditingController();
  final _repoCtrl = TextEditingController();
  final _branchCtrl = TextEditingController(text: 'main');
  String _environment = 'sandbox';

  @override
  void dispose() {
    _instructionsCtrl.dispose();
    _repoCtrl.dispose();
    _branchCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(newTaskProvider.notifier).submit(
          instructions: _instructionsCtrl.text.trim(),
          repository: _repoCtrl.text.trim(),
          branch: _branchCtrl.text.trim(),
          environment: _environment,
        );

    if (success && mounted) {
      final task = ref.read(newTaskProvider).createdTask!;
      context.pushReplacement('/tasks/${task.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(newTaskProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('새 작업')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('작업 지시사항', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _instructionsCtrl,
              decoration: const InputDecoration(
                hintText: 'Codex에게 시킬 작업을 자세히 설명하세요...\n\n예: "LoginActivity에서 null pointer 오류를 수정하고 단위 테스트를 추가해 주세요"',
                alignLabelWithHint: true,
              ),
              maxLines: 6,
              textInputAction: TextInputAction.newline,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return '지시사항을 입력하세요';
                if (v.trim().length < 10) return '더 구체적으로 작성해 주세요';
                return null;
              },
            ),
            const SizedBox(height: 24),

            Text('저장소 (선택)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _repoCtrl,
              decoration: const InputDecoration(
                hintText: 'github.com/username/repo',
                prefixIcon: Icon(Icons.source_outlined),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 16),

            Text('브랜치', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _branchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.call_split),
              ),
            ),
            const SizedBox(height: 24),

            Text('실행 환경', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'sandbox',
                  label: Text('샌드박스'),
                  icon: Icon(Icons.science_outlined),
                ),
                ButtonSegment(
                  value: 'live',
                  label: Text('실제 환경'),
                  icon: Icon(Icons.public),
                ),
              ],
              selected: {_environment},
              onSelectionChanged: (s) => setState(() => _environment = s.first),
            ),
            const SizedBox(height: 8),
            Text(
              _environment == 'sandbox'
                  ? '샌드박스: 실제 코드에 영향을 주지 않는 안전한 테스트 환경'
                  : '실제 환경: 실제 저장소에 코드 변경이 적용됩니다',
              style: theme.textTheme.bodySmall?.copyWith(
                color: _environment == 'live'
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),

            if (state.error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  state.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],

            const SizedBox(height: 32),
            FilledButton(
              onPressed: state.isSubmitting ? null : _submit,
              child: state.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Codex에 전송'),
            ),
          ],
        ),
      ),
    );
  }
}
