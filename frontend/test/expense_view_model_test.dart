import 'package:flutter_test/flutter_test.dart';
import 'package:smart_expense/features/expenses/models/expense.dart';
import 'package:smart_expense/features/expenses/repositories/demo_expense_repository.dart';
import 'package:smart_expense/features/expenses/viewmodels/expense_view_model.dart';

void main() {
  late DemoExpenseRepository repository;
  late ExpenseViewModel viewModel;

  setUp(() {
    repository = DemoExpenseRepository();
    viewModel = ExpenseViewModel(
      demoRepository: repository,
      apiRepository: repository,
      demo: true,
    );
  });
  tearDown(() => viewModel.dispose());

  test('loads synthetic expenses and calculates monthly spending', () async {
    await viewModel.load();
    expect(viewModel.expenses, isNotEmpty);
    expect(viewModel.monthTotal, greaterThan(0));
    expect(
      viewModel.expenses.every((expense) => expense.id.startsWith('demo-')),
      isTrue,
    );
  });

  test('searches, filters, saves, and deletes expenses', () async {
    await viewModel.load();
    viewModel.filter('Groceries');
    expect(
      viewModel.expenses.every((expense) => expense.category == 'Groceries'),
      isTrue,
    );
    viewModel.search('Marjane');
    expect(
      viewModel.expenses.every(
        (expense) =>
            expense.merchant.contains('Marjane') ||
            expense.title.contains('Marjane'),
      ),
      isTrue,
    );
    final added = Expense(
      id: 'local-test',
      title: 'Test lunch',
      merchant: 'Test Café',
      category: 'Dining',
      amount: 27,
      date: DateTime.now(),
    );
    await viewModel.save(added);
    viewModel.filter('All');
    viewModel.search('Test lunch');
    expect(viewModel.expenses.single.id, 'local-test');
    await viewModel.remove('local-test');
    viewModel.search('Test lunch');
    expect(viewModel.expenses, isEmpty);
  });
}
