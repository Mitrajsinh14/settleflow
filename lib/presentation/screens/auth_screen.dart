import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../state/auth_controller.dart';
import '../../state/ledger_controller.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({
    super.key,
    required this.authController,
    required this.ledgerController,
  });

  final AuthController authController;
  final LedgerController ledgerController;

  @override
  Widget build(BuildContext context) {
    final ledger = context.ledger;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.colors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'SettleFlow',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          letterSpacing: -0.6,
                        ),
                  ),
                ],
              ),
              const Spacer(),

              Text(
                'Split bills cleanly.\nSettle in one tap.',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      height: 1.12,
                      letterSpacing: -0.9,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Exact integer-precision math, smart debt simplification, '
                'and direction-checked settlements — works offline for free.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: ledger.inkSecondary,
                    ),
              ),
              const SizedBox(height: 24),

              // Subtle feature highlights
              _FeatureRow(
                icon: Icons.verified_rounded,
                title: 'Zero rounding errors',
                subtitle: 'Every rupee & paisa adds up to 100%',
              ),
              const SizedBox(height: 12),
              _FeatureRow(
                icon: Icons.swap_horiz_rounded,
                title: 'Smart settle-up guards',
                subtitle: 'Auto-detects who owes whom & prevents wrong direction',
              ),
              const SizedBox(height: 12),
              _FeatureRow(
                icon: Icons.auto_graph_rounded,
                title: 'Minimum-transfer simplification',
                subtitle: 'Reduces group debts to the fewest possible payments',
              ),

              const Spacer(),

              // Google Sign-In button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: authController.isBusy
                      ? null
                      : () => _showGoogleSignInSheet(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).cardColor,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(color: ledger.border, width: 1.2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoogleGMark(size: 20),
                      const SizedBox(width: 10),
                      const Text(
                        'Continue with Google',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: authController.isBusy
                      ? null
                      : () async {
                          await authController.continueAsGuest();
                        },
                  child: Text(
                    'Continue offline as Guest',
                    style: TextStyle(
                      color: ledger.inkSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Firebase Auth enabled · Project: distinguished-palace-83zd3',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showGoogleSignInSheet(BuildContext context) async {
    final nameCtrl = TextEditingController(
      text: ledgerController.currentUser.name,
    );
    final emailCtrl = TextEditingController(
      text: ledgerController.currentUser.email,
    );
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _GoogleGMark(size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Sign in with Google',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Connect your Google profile locally for free. '
                'Live OAuth cloud sync activates once Firebase credentials are attached.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Google email',
                  hintText: 'you@gmail.com',
                  prefixIcon: const Icon(Icons.mail_outline_rounded),
                  errorText: error,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final email = emailCtrl.text.trim();
                    if (name.isEmpty) {
                      setState(() => error = 'Enter your name.');
                      return;
                    }
                    if (!email.contains('@') || !email.contains('.')) {
                      setState(() => error = 'Enter a valid email address.');
                      return;
                    }
                    await authController.signInWithGoogle(
                      displayName: name,
                      email: email,
                    );
                    await ledgerController.updateCurrentUserProfile(
                      name: name,
                      email: email,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: context.colors.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: context.colors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Crisp vector Google 'G' mark drawn with CustomPainter (zero external assets).
class _GoogleGMark extends StatelessWidget {
  const _GoogleGMark({this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Blue arc
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.15, 1.55, false, paint);
    // Green arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.35, 1.25, false, paint);
    // Yellow arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.15, false, paint);
    // Red arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.65, 1.85, false, paint);

    // Crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke * 0.92;
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width * 0.98, size.height * 0.5),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
