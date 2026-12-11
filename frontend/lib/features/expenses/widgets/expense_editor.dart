import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../viewmodels/expense_view_model.dart';

const expenseCategories = [
  'Groceries',
  'Dining',
  'Transport',
  'Bills',
  'Health',
  'Shopping',
  'Entertainment',
  'Other',
];

Future<void> showExpenseEditor(BuildContext context, {Expense? expense}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ExpenseEditorSheet(expense: expense),
  );
}

class _ExpenseEditorSheet extends StatefulWidget {
  const _ExpenseEditorSheet({this.expense});
  final Expense? expense;

  @override
  State<_ExpenseEditorSheet> createState() => _ExpenseEditorSheetState();
}

class _ExpenseEditorSheetState extends State<_ExpenseEditorSheet> {
  late final TextEditingController description;
  late final TextEditingController amount;
  final form = GlobalKey<FormState>();
  late String category;

  @override
  void initState() {
    super.initState();
    description = TextEditingController(text: widget.expense?.title ?? '');
    amount = TextEditingController(
      text: widget.expense?.amount.toStringAsFixed(2) ?? '',
    );
    category = widget.expense?.category ?? expenseCategories.first;
  }

  @override
  void dispose() {
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expense = widget.expense;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        4,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                expense == null ? 'New expense' : 'Edit expense',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: description,
                autofocus: expense == null,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.edit_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Add a short description'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (MAD)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final parsed = double.tryParse(
                    (value ?? '').replaceAll(',', '.'),
                  );
                  return parsed == null || parsed <= 0
                      ? 'Enter an amount above zero'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final item in expenseCategories)
                    DropdownMenuItem(value: item, child: Text(item)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => category = value);
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  final parsed = double.parse(amount.text.replaceAll(',', '.'));
                  final item = Expense(
                    id: expense?.id ??
                        'local-${DateTime.now().microsecondsSinceEpoch}',
                    title: description.text.trim(),
                    category: category,
                    amount: parsed,
                    date: expense?.date ?? DateTime.now(),
                    merchant: expense?.merchant ?? '',
                  );
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final saved =
                      await context.read<ExpenseViewModel>().save(item);
                  if (!mounted) return;
                  if (saved) {
                    navigator.pop();
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not save this expense. Please try again.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Save expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData categoryIcon(String category) => switch (category) {
      'Groceries' => Icons.shopping_basket_outlined,
      'Dining' => Icons.restaurant_outlined,
      'Transport' => Icons.directions_car_filled_outlined,
      'Bills' => Icons.receipt_outlined,
      'Health' => Icons.favorite_border_rounded,
      'Shopping' => Icons.shopping_bag_outlined,
      'Entertainment' => Icons.movie_outlined,
      _ => Icons.more_horiz_rounded,
    };
