import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../viewmodels/expense_view_model.dart';
import '../widgets/expense_editor.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final vm = context.watch<ExpenseViewModel>();
    final money = NumberFormat.currency(
      name: 'MAD',
      symbol: 'MAD ',
      decimalDigits: 2,
    );
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.expenses,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => showExpenseEditor(context),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: vm.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: s.search,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => _showFilters(context, vm),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final category in ['All', ...expenseCategories])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category == 'All' ? s.all : category),
                            selected: vm.categoryFilter == category,
                            onSelected: (_) => vm.filter(category),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: vm.isLoading && vm.expenses.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : vm.expenses.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(30),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.receipt_long_outlined,
                                size: 48,
                                color: AppColors.muted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                vm.error ??
                                    'No matching expenses. Try another search or add an expense.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
                        itemCount: vm.expenses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final expense = vm.expenses[index];
                          return Dismissible(
                            key: ValueKey(expense.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              decoration: BoxDecoration(
                                color: Colors.red.shade100,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                            ),
                            confirmDismiss: (_) async =>
                                await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Delete expense?'),
                                    content: Text(
                                      'Remove “${expense.title}” from your history?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ) ??
                                false,
                            onDismissed: (_) => vm.remove(expense.id),
                            child: Card(
                              child: ListTile(
                                onTap: () => showExpenseEditor(context,
                                    expense: expense),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFFEAF6EE),
                                  foregroundColor: AppColors.green,
                                  child: Icon(categoryIcon(expense.category)),
                                ),
                                title: Text(
                                  expense.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${expense.category} · ${DateFormat('MMM d, y').format(expense.date)}',
                                ),
                                trailing: Text(
                                  money.format(expense.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _showFilters(BuildContext context, ExpenseViewModel vm) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Filter expenses',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              const SizedBox(height: 12),
              for (final category in ['All', ...expenseCategories])
                ListTile(
                  title: Text(category),
                  trailing: vm.categoryFilter == category
                      ? const Icon(Icons.check, color: AppColors.green)
                      : null,
                  onTap: () {
                    vm.filter(category);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      );
}
