import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../core/currency.dart';
import '../../state/auth_controller.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.authController,
  });

  final LedgerController controller;
  final AuthController? authController;

  @override
  Widget build(BuildContext context) {
    final authUser = authController?.user;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),

        // Profile Card
        Card(
          child: Column(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: AvatarBadge(member: controller.currentUser, radius: 22),
                title: Text(
                  controller.currentUser.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(
                  controller.currentUser.email.isEmpty
                      ? 'Local offline account'
                      : controller.currentUser.email,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: authUser != null
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: authUser.isGoogle
                              ? context.colors.primaryContainer
                              : context.ledger.surfaceAlt,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          authUser.isGoogle ? 'Google' : 'Offline',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: authUser.isGoogle
                                ? context.colors.primary
                                : context.ledger.inkMuted,
                          ),
                        ),
                      )
                    : null,
              ),
              if (authController != null) ...[
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: context.ledger.negative,
                  ),
                  title: Text(
                    'Sign out / Switch account',
                    style: TextStyle(
                      color: context.ledger.negative,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () => authController!.signOut(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text('Preferences', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.currency_exchange_rounded),
                title: const Text('Default currency'),
                subtitle: Text(
                  '${controller.defaultCurrency.code} · ${controller.defaultCurrency.name}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickCurrency(context),
              ),
              const Divider(indent: 56),
              ListTile(
                leading: const Icon(Icons.brightness_6_rounded),
                title: const Text('Appearance'),
                subtitle: Text(switch (controller.themeMode) {
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                  ThemeMode.system => 'Follow system',
                }),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickTheme(context),
              ),
              const Divider(indent: 56),
              SwitchListTile(
                secondary: const Icon(Icons.auto_graph_rounded),
                title: const Text('Simplify debts by default'),
                subtitle: const Text('Enabled for newly created groups'),
                value: controller.simplifyByDefault,
                onChanged: controller.setSimplifyByDefault,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text('Data & Backup', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.upload_file_rounded),
                title: const Text('Export JSON backup'),
                subtitle: const Text('Copy complete ledger snapshot'),
                onTap: () => _showExportDialog(context),
              ),
              const Divider(indent: 56),
              ListTile(
                leading: const Icon(Icons.download_for_offline_rounded),
                title: const Text('Restore from JSON backup'),
                subtitle: const Text('Validate and import a saved snapshot'),
                onTap: () => _showImportDialog(context),
              ),
              const Divider(indent: 56),
              ListTile(
                leading: Icon(Icons.restore_rounded, color: context.ledger.negative),
                title: Text(
                  'Reset sample data',
                  style: TextStyle(color: context.ledger.negative),
                ),
                subtitle: const Text('Restores default demo groups and expenses'),
                onTap: () => _confirmReset(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Cloud Sync (Free Starter Tier)',
            style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.cloud_done_rounded,
                    color: context.ledger.positive),
                title: const Text('Firebase Connected'),
                subtitle: const Text(
                  'Project: distinguished-palace-83zd3 · DB: settleflow-db',
                ),
              ),
              const Divider(indent: 56),
              const ListTile(
                leading: Icon(Icons.verified_user_rounded),
                title: Text('Google Sign-In Enabled'),
                subtitle: Text('Region: asia-east1 · Firestore rules deployed'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'SettleFlow v1.2.0 · Offline-first Integer Ledger',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  void _pickCurrency(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text('Default currency', style: Theme.of(ctx).textTheme.titleLarge),
          ),
          ...Currencies.all.map((c) {
            final selected = c.code == controller.defaultCurrencyCode;
            return ListTile(
              leading: Text(
                c.symbol,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      color: context.colors.primary,
                    ),
              ),
              title: Text('${c.code} · ${c.name}'),
              trailing: selected ? Icon(Icons.check_rounded, color: context.colors.primary) : null,
              onTap: () async {
                await controller.setDefaultCurrency(c.code);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            );
          }),
        ],
      ),
    );
  }

  void _pickTheme(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          for (final entry in const [
            (ThemeMode.system, 'Follow system', Icons.settings_suggest_rounded),
            (ThemeMode.light, 'Light', Icons.light_mode_rounded),
            (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
          ])
            ListTile(
              leading: Icon(entry.$3),
              title: Text(entry.$2),
              trailing: controller.themeMode == entry.$1
                  ? Icon(Icons.check_rounded, color: context.colors.primary)
                  : null,
              onTap: () async {
                await controller.setThemeMode(entry.$1);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    final json = controller.exportBackupJson();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSON Backup'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: json));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backup JSON copied to clipboard')),
              );
            },
            child: const Text('Copy JSON'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final inputCtrl = TextEditingController();
    String? error;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Restore Backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: inputCtrl,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Paste exported SettleFlow JSON here',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final err = await controller.importBackupJson(inputCtrl.text);
                if (err != null) {
                  setState(() => error = err);
                  return;
                }
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Backup restored successfully')),
                  );
                }
              },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset sample data?'),
        content: const Text(
          'This replaces your current local ledger with the default demo groups and expenses.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.resetDemoData();
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sample data restored')),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}
