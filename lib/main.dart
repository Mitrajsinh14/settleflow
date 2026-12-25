import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'data/auth_service.dart';
import 'data/ledger_repository.dart';
import 'presentation/app_shell.dart';
import 'presentation/screens/auth_screen.dart';
import 'state/auth_controller.dart';
import 'state/ledger_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = LedgerController(
    repository: LocalJsonLedgerRepository(),
  );
  final authController = AuthController(
    authService: LocalJsonAuthService(),
  );
  controller.initialize();
  authController.initialize();
  runApp(
    SettleFlowApp(
      controller: controller,
      authController: authController,
    ),
  );
}

class SettleFlowApp extends StatelessWidget {
  const SettleFlowApp({
    super.key,
    required this.controller,
    this.authController,
  });

  final LedgerController controller;
  final AuthController? authController;

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      controller,
      if (authController != null) authController!,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final showAuth = authController != null &&
            authController!.initialized &&
            !authController!.isSignedIn;

        return MaterialApp(
          title: 'SettleFlow',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          home: showAuth
              ? AuthScreen(
                  authController: authController!,
                  ledgerController: controller,
                )
              : AppShell(
                  controller: controller,
                  authController: authController,
                ),
        );
      },
    );
  }
}
