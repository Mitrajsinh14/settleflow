import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'data/ledger_repository.dart';
import 'presentation/app_shell.dart';
import 'state/ledger_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = LedgerController(
    repository: LocalJsonLedgerRepository(),
  );
  controller.initialize();
  runApp(SettleFlowApp(controller: controller));
}

class SettleFlowApp extends StatelessWidget {
  const SettleFlowApp({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'SettleFlow',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          home: AppShell(controller: controller),
        );
      },
    );
  }
}
