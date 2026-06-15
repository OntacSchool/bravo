import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'notifications/fcm_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase 초기화 (google-services.json / GoogleService-Info.plist 필요)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('[Firebase] Init skipped: $e');
  }

  runApp(const ProviderScope(child: CodexControllerApp()));
}

class CodexControllerApp extends ConsumerWidget {
  const CodexControllerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // FCM 초기화 (한 번만)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(fcmHandlerProvider).initialize();
    });

    return MaterialApp.router(
      title: 'Codex Controller',
      theme: codexTheme,
      darkTheme: codexDarkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
