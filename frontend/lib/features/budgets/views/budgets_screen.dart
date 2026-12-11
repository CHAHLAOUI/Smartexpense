import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/viewmodels/settings_view_model.dart';
import '../../../core/network/api_client.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../expenses/viewmodels/expense_view_model.dart';
import '../../expenses/widgets/expense_editor.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});
  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  Map<String, double> _budgets = {
    'Monthly total': 7000,
    'Groceries': 2200,
    'Dining': 1000,
    'Transport': 800,
    'Bills': 1200,
  };
  bool _loaded = false;
  String? _loadError;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthViewModel>();
    if (auth.isDemo) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('smart_expense_budgets');
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _budgets = json.map(
          (key, value) => MapEntry(key, (value as num).toDouble()),
        );
      }
    } else {
      try {
        final now = DateTime.now();
        final period =
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-01';
        final response = await context.read<ApiClient>().dio.get<List<dynamic>>(
          '/budgets',
          queryParameters: {'period': period},
        );
        final records = response.data ?? [];
        if (records.isNotEmpty) {
          _budgets = {
            for (final item in records)
              (item as Map<String, dynamic>)['category'] as String:
                  ((item['amount']) as num).toDouble(),
          };
        }
      } on DioException {
        _loadError =
            'Saved budgets could not be loaded. You can retry when the API is available.';
      }
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _persist() async {
    if (context.read<AuthViewModel>().isDemo) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('smart_expense_budgets', jsonEncode(_budgets));
      return;
    }
    final now = DateTime.now();
    final period =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-01';
    try {
      for (final item in _budgets.entries) {
        await context.read<ApiClient>().dio.post(
          '/budgets',
          data: {
            'category': item.key,
            'amount': item.value,
            'period': period,
            'currency': 'MAD',
          },
        );
      }
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Budget could not be saved. Check your connection.'),
          ),
        );
      }
    }
  }

  Future<void> _editBudget(String category) async {
    final controller = TextEditingController(
      text: (_budgets[category] ?? 1000).toStringAsFixed(0),
    );
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$category budget'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Monthly limit (MAD)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              double.tryParse(controller.text.replaceAll(',', '.')),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value > 0) {
      setState(() => _budgets[category] = value);
      await _persist();
    }
  }

  Future<void> _addBudget() async {
    String category = 'Other';
    final controller = TextEditingController();
    final result = await showDialog<(String, double)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create category budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: category,
                items: [
                  for (final c in expenseCategories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Limit (MAD)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(
                  controller.text.replaceAll(',', '.'),
                );
                if (amount != null && amount > 0) {
                  Navigator.pop(context, (category, amount));
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null) {
      setState(() => _budgets[result.$1] = result.$2);
      await _persist();
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseViewModel>();
    final notificationsEnabled =
        context.watch<SettingsViewModel>().notificationsEnabled;
    final money = NumberFormat.currency(
      name: 'MAD',
      symbol: 'MAD ',
      decimalDigits: 0,
    );
    final totals = expenses.categoryTotals;
    final spentAll = expenses.monthTotal;
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBudget,
        icon: const Icon(Icons.add),
        label: const Text('Add budget'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Text(
            'Budgets',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            DateFormat('MMMM y').format(DateTime.now()),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          if (_loadError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _loadError!,
                style: const TextStyle(color: AppColors.red),
              ),
            ),
          for (final entry in _budgets.entries)
            _BudgetCard(
              category: entry.key,
              spent: entry.key == 'Monthly total'
                  ? spentAll
                  : (totals[entry.key] ?? 0),
              limit: entry.value,
              money: money,
              showAlert: notificationsEnabled,
              onEdit: () => _editBudget(entry.key),
            ),
          const SizedBox(height: 10),
          const Text(
            'Alerts appear when a budget reaches 80% of its monthly limit. Budget reminders are shown in-app.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.category,
    required this.spent,
    required this.limit,
    required this.money,
    required this.showAlert,
    required this.onEdit,
  });
  final String category;
  final double spent, limit;
  final NumberFormat money;
  final bool showAlert;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) {
    final ratio = (spent / limit).clamp(0.0, 1.0);
    final alert = spent >= limit * .8;
    final over = spent > limit;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFEAF6EE),
                  foregroundColor: AppColors.green,
                  child: Icon(
                    category == 'Monthly total'
                        ? Icons.calendar_month_outlined
                        : categoryIcon(category),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${money.format(spent)} spent of ${money.format(limit)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit budget',
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: over
                    ? AppColors.red
                    : alert
                        ? AppColors.gold
                        : AppColors.primary,
                backgroundColor: Theme.of(context).dividerColor,
              ),
            ),
            if (alert && showAlert)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Icon(
                      over
                          ? Icons.error_outline
                          : Icons.notifications_active_outlined,
                      size: 16,
                      color: over ? AppColors.red : AppColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      over
                          ? 'Budget exceeded by ${money.format(spent - limit)}'
                          : 'You have used ${(ratio * 100).round()}% of this budget',
                      style: TextStyle(
                        fontSize: 12,
                        color: over ? AppColors.red : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
