import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/viewmodels/settings_view_model.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../expenses/viewmodels/expense_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settings = context.watch<SettingsViewModel>();
    final auth = context.watch<AuthViewModel>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
      children: [
        Text(
          s.settings,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Salma Amrani'),
                subtitle: Text(
                  auth.isDemo
                      ? 'demo@smartexpense.local · Demo account'
                      : 'Signed in to SmartExpense',
                ),
              ),
              const Divider(height: 1, indent: 56),
              const ListTile(
                leading: Icon(Icons.payments_outlined),
                title: Text('Currency'),
                subtitle: Text('Moroccan dirham · MAD'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          s.appearance,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(s.darkMode),
                value: settings.themeMode == ThemeMode.dark,
                onChanged: settings.setDark,
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(s.language),
                trailing: DropdownButton<String>(
                  value: settings.locale.languageCode,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'fr', child: Text('Français')),
                    DropdownMenuItem(value: 'ar', child: Text('العربية')),
                  ],
                  onChanged: (value) {
                    if (value != null) settings.setLocale(value);
                  },
                ),
              ),
              const Divider(height: 1, indent: 56),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Budget notifications'),
                subtitle: const Text('In-app reminders at 80% of a limit'),
                value: settings.notificationsEnabled,
                onChanged: settings.setNotifications,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Reports',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.table_view_outlined),
                title: Text(s.exportCsv),
                subtitle: const Text(
                  'Share a spreadsheet of your expense history',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _exportCsv(context),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(s.exportPdf),
                subtitle: const Text('Create a simple monthly expense report'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _exportPdf(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Account',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: Text(s.logout),
                onTap: () => context.read<AuthViewModel>().logout(),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppColors.red,
                ),
                title: const Text(
                  'Delete account',
                  style: TextStyle(color: AppColors.red),
                ),
                onTap: () => _deleteAccount(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        const Text(
          'SmartExpense · Portfolio MVP',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    final expenses = context.read<ExpenseViewModel>().expenses;
    String escape(String value) {
      var safe = value.replaceAll('"', '""');
      if (safe.startsWith(RegExp(r'[=+\-@]'))) safe = "'$safe";
      return '"$safe"';
    }

    final rows = <String>['Date,Description,Merchant,Category,Amount,Currency'];
    rows.addAll(
      expenses.map(
        (e) => [
          e.date.toIso8601String().split('T').first,
          e.title,
          e.merchant,
          e.category,
          e.amount.toStringAsFixed(2),
          'MAD',
        ].map(escape).join(','),
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/smartexpense-report.csv');
    await file.writeAsBytes([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(rows.join('\r\n')),
    ]);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'SmartExpense export'),
    );
  }

  Future<void> _exportPdf(BuildContext context) async {
    final now = DateTime.now();
    final expenses = context
        .read<ExpenseViewModel>()
        .expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
    final total = expenses.fold<double>(0, (sum, item) => sum + item.amount);
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'SmartExpense · Monthly report',
            style: const pw.TextStyle(
                fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(DateTime.now().toIso8601String().substring(0, 7)),
          pw.SizedBox(height: 16),
          pw.Text('Total expenses: MAD ${total.toStringAsFixed(2)}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Description', 'Category', 'MAD'],
            data: [
              for (final e in expenses)
                [
                  e.date.toIso8601String().substring(0, 10),
                  e.title,
                  e.category,
                  e.amount.toStringAsFixed(2),
                ],
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Generated by SmartExpense. This report is for personal tracking, not professional financial advice.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/smartexpense-report.pdf');
    await file.writeAsBytes(await doc.save());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'SmartExpense report'),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This permanently deletes your account and its expense, budget, and refresh-token records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final auth = context.read<AuthViewModel>();
    if (!auth.isDemo) {
      try {
        await context.read<ApiClient>().dio.delete('/auth/me');
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Account deletion could not be completed. Please try again.',
              ),
            ),
          );
        }
        return;
      }
    }
    await auth.logout();
  }
}
