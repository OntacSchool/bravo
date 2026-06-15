import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_state.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);
    final user = authAsync.valueOrNull is AuthAuthenticated
        ? (authAsync.valueOrNull as AuthAuthenticated).user
        : null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        children: [
          // Account section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('계정', style: theme.textTheme.labelLarge),
          ),
          if (user != null) ...[
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('이메일'),
              subtitle: Text(user.email),
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium_outlined),
              title: const Text('구독 플랜'),
              subtitle: Text(_tierLabel(user.subscriptionTier)),
              trailing: _TierChip(tier: user.subscriptionTier),
            ),
          ],
          const Divider(),

          // Notifications section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text('알림', style: theme.textTheme.labelLarge),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('작업 완료 알림'),
            subtitle: const Text('작업이 완료되거나 승인이 필요할 때 알림'),
            value: true,
            onChanged: (_) {},
          ),
          SwitchListTile(
            secondary: const Icon(Icons.error_outline),
            title: const Text('오류 알림'),
            subtitle: const Text('작업 실패 시 알림'),
            value: true,
            onChanged: (_) {},
          ),
          const Divider(),

          // App info section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text('앱 정보', style: theme.textTheme.labelLarge),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('버전'),
            trailing: Text('1.0.0'),
          ),
          const Divider(),

          // Logout
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('로그아웃',
                style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }

  String _tierLabel(String tier) {
    return switch (tier) {
      'plus' => 'ChatGPT Plus',
      'pro' => 'ChatGPT Pro',
      'team' => 'ChatGPT Team',
      'enterprise' => 'Enterprise',
      _ => 'Free',
    };
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('로그아웃'),
        content: const Text('정말 로그아웃하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }
}

class _TierChip extends StatelessWidget {
  const _TierChip({required this.tier});

  final String tier;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (tier) {
      'plus' => (Colors.green, 'Plus'),
      'pro' => (Colors.purple, 'Pro'),
      'team' => (Colors.blue, 'Team'),
      'enterprise' => (Colors.orange, 'Enterprise'),
      _ => (Colors.grey, 'Free'),
    };

    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      backgroundColor: color.withValues(alpha: 0.12),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.bold),
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
    );
  }
}
