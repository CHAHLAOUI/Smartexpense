import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../expenses/viewmodels/expense_view_model.dart';
import '../../expenses/widgets/expense_editor.dart';
import '../../expenses/models/expense.dart';
import '../../scanner/widgets/receipt_scanner_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final vm = context.watch<ExpenseViewModel>();
    final auth = context.watch<AuthViewModel>();
    final recent = vm.expenses.take(4).toList();
    final spend = vm.monthTotal;
    final delta = spend - vm.previousMonthTotal;
    final currency = NumberFormat.currency(
      name: 'MAD',
      symbol: 'MAD ',
      decimalDigits: 2,
    );
    final categories = vm.categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCategory = categories.isEmpty ? 1.0 : categories.first.value;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showExpenseEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addExpense),
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.goodMorning,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              'Salma',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      if (auth.isDemo)
                        Chip(
                          avatar: const Icon(Icons.science_outlined, size: 17),
                          label: Text(s.demoMode),
                          visualDensity: VisualDensity.compact,
                        ),
                      IconButton.filledTonal(
                        onPressed: () => showReceiptScanner(context),
                        icon: const Icon(Icons.document_scanner_outlined),
                        tooltip: s.scanReceipt,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _SummaryCard(
                    total: currency.format(spend),
                    delta: delta,
                    label: s.monthlySpend,
                  ),
                  const SizedBox(height: 22),
                  _WeeklyChart(expenses: vm.expenses),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.categories,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${categories.length} categories',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (categories.isEmpty)
                    const _EmptyCard(
                      message: 'Your category totals will appear here.',
                    ),
                  for (final item in categories.take(4))
                    _CategoryRow(
                      name: item.key,
                      amount: currency.format(item.value),
                      progress: item.value / maxCategory,
                    ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.recent,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: () => context.go('/expenses'),
                        child: Text(s.seeAll),
                      ),
                    ],
                  ),
                  if (vm.isLoading && recent.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  if (!vm.isLoading && recent.isEmpty)
                    const _EmptyCard(
                      message:
                          'No expenses yet. Add your first one to get started.',
                    ),
                  for (final expense in recent)
                    _RecentExpense(expense: expense, money: currency),
                  const SizedBox(height: 16),
                  _InsightCard(
                    spend: spend,
                    topCategory:
                        categories.isEmpty ? null : categories.first.key,
                    demo: auth.isDemo,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.delta,
    required this.label,
  });
  final String total;
  final double delta;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .12),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 9),
              Text(label, style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              total,
              style: const TextStyle(
                fontSize: 35,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  delta <= 0
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  size: 17,
                  color:
                      delta <= 0 ? AppColors.primary : const Color(0xFFFFB2A9),
                ),
                const SizedBox(width: 5),
                Text(
                  delta <= 0
                      ? 'Spending is lower this month'
                      : 'Compared with last month',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.expenses});
  final List<Expense> expenses;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - i)),
    );
    final values = [
      for (final day in days)
        expenses
            .where(
              (e) =>
                  e.date.year == day.year &&
                  e.date.month == day.month &&
                  e.date.day == day.day,
            )
            .fold(0.0, (sum, e) => sum + e.amount),
    ];
    final max = values.fold(1.0, (a, b) => a > b ? a : b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 17, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Spending this week',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.more_horiz),
              ],
            ),
            const SizedBox(height: 21),
            SizedBox(
              height: 108,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 76 * values[i] / max,
                            constraints: const BoxConstraints(minHeight: 5),
                            width: 18,
                            decoration: BoxDecoration(
                              color: i == 6
                                  ? AppColors.primary
                                  : const Color(0xFFE7ECD9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            DateFormat('EE').format(days[i]).substring(0, 1),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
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

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.amount,
    required this.progress,
  });
  final String name, amount;
  final double progress;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF6EE),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(categoryIcon(name), color: AppColors.green, size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        amount,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: Theme.of(context).dividerColor,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _RecentExpense extends StatelessWidget {
  const _RecentExpense({required this.expense, required this.money});
  final Expense expense;
  final NumberFormat money;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF6EE),
          foregroundColor: AppColors.green,
          child: Icon(categoryIcon(expense.category)),
        ),
        title: Text(
          expense.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${expense.category} · ${DateFormat('MMM d').format(expense.date)}',
        ),
        trailing: Text(
          '−${money.format(expense.amount)}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
        ),
      );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.spend,
    required this.topCategory,
    required this.demo,
  });
  final double spend;
  final String? topCategory;
  final bool demo;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF6EE),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.auto_awesome_rounded, color: AppColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    demo ? 'Demo insight' : 'Monthly insight',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    topCategory == null
                        ? 'Add an expense to see a spending summary.'
                        : 'Your highest spend is $topCategory. You have logged ${NumberFormat('#,##0').format(spend)} MAD this month.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.ink),
                  ),
                  if (demo)
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Text(
                        'Generated from synthetic demo data.',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
