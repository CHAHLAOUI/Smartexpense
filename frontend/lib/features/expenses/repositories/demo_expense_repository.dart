import '../models/expense.dart';
import 'expense_repository.dart';

class DemoExpenseRepository implements ExpenseRepository {
  DemoExpenseRepository() : _items = _seed();
  final List<Expense> _items;

  static List<Expense> _seed() {
    final now = DateTime.now();
    final samples = <(String, String, double, int, String)>[
      ('Weekly groceries', 'Groceries', 428.50, 0, 'Marjane'),
      ('Coffee with Sara', 'Dining', 58, 1, 'Café Bloom'),
      ('Taxi ride', 'Transport', 42, 1, 'Careem'),
      ('Internet bill', 'Bills', 349, 3, 'Orange Maroc'),
      ('Pharmacy', 'Health', 127.75, 5, 'Pharmacie Centrale'),
      ('Lunch', 'Dining', 86, 6, 'La Table Verte'),
      ('Book', 'Shopping', 115, 8, 'Librairie Al Maarif'),
      ('Fuel', 'Transport', 320, 10, 'Afriquia'),
      ('Vegetables', 'Groceries', 94, 12, 'Marché Central'),
      ('Streaming', 'Entertainment', 79, 15, 'Subscription'),
      ('Monthly groceries', 'Groceries', 1980, 38, 'Marjane'),
      ('Dining out', 'Dining', 720, 42, 'Casablanca Garden'),
      ('Transport', 'Transport', 515, 46, 'Careem'),
      ('Utilities', 'Bills', 1080, 50, 'Lydec'),
    ];
    return [
      for (var i = 0; i < samples.length; i++)
        Expense(
          id: 'demo-$i',
          title: samples[i].$1,
          category: samples[i].$2,
          amount: samples[i].$3,
          date: DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(Duration(days: samples[i].$4)),
          merchant: samples[i].$5,
        ),
    ];
  }

  @override
  Future<List<Expense>> list() async => List.unmodifiable(_items);
  @override
  Future<void> create(Expense expense) async => _items.insert(0, expense);
  @override
  Future<void> update(Expense expense) async {
    final index = _items.indexWhere((item) => item.id == expense.id);
    if (index >= 0) _items[index] = expense;
  }

  @override
  Future<void> delete(String id) async =>
      _items.removeWhere((item) => item.id == id);
}
