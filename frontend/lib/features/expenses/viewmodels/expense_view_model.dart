import 'package:flutter/foundation.dart';

import '../models/expense.dart';
import '../repositories/expense_repository.dart';

class ExpenseViewModel extends ChangeNotifier {
  ExpenseViewModel({
    required this.demoRepository,
    required this.apiRepository,
    required bool demo,
  }) : _repository = demo ? demoRepository : apiRepository {
    load();
  }
  final ExpenseRepository demoRepository;
  final ExpenseRepository apiRepository;
  ExpenseRepository _repository;
  List<Expense> _expenses = [];
  bool isLoading = true;
  String? error;
  String query = '';
  String categoryFilter = 'All';
  int _loadSequence = 0;

  void setDemoMode(bool value) {
    final next = value ? demoRepository : apiRepository;
    if (identical(next, _repository)) return;
    _repository = next;
    isLoading = true;
    load();
  }

  List<Expense> get expenses {
    final matching = _expenses
        .where(
          (e) =>
              (categoryFilter == 'All' || e.category == categoryFilter) &&
              ('${e.title} ${e.merchant} ${e.category}'.toLowerCase().contains(
                    query.toLowerCase(),
                  )),
        )
        .toList();
    matching.sort((a, b) => b.date.compareTo(a.date));
    return matching;
  }

  double get monthTotal {
    final now = DateTime.now();
    return _expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0, (sum, e) => sum + e.amount);
  }

  double get previousMonthTotal {
    final now = DateTime.now();
    final previous = DateTime(now.year, now.month - 1);
    return _expenses
        .where(
          (e) => e.date.year == previous.year && e.date.month == previous.month,
        )
        .fold(0, (sum, e) => sum + e.amount);
  }

  Map<String, double> get categoryTotals {
    final totals = <String, double>{};
    final now = DateTime.now();
    for (final expense in _expenses.where(
      (e) => e.date.year == now.year && e.date.month == now.month,
    )) {
      totals.update(
        expense.category,
        (value) => value + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }
    return totals;
  }

  Future<void> load() async {
    final sequence = ++_loadSequence;
    try {
      final result = await _repository.list();
      if (sequence == _loadSequence) {
        _expenses = result;
        error = null;
      }
    } catch (_) {
      if (sequence == _loadSequence) {
        error =
            'Could not connect to your account. Try again or use demo mode.';
      }
    }
    if (sequence == _loadSequence) {
      isLoading = false;
      notifyListeners();
    }
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void filter(String value) {
    categoryFilter = value;
    notifyListeners();
  }

  Future<bool> save(Expense expense) async {
    try {
      final exists = _expenses.any((e) => e.id == expense.id);
      if (exists) {
        await _repository.update(expense);
      } else {
        await _repository.create(expense);
      }
      await load();
      return error == null;
    } catch (_) {
      error = 'Could not save this expense. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> remove(String id) async {
    try {
      await _repository.delete(id);
      await load();
    } catch (_) {
      error = 'Could not delete this expense. Please try again.';
      notifyListeners();
    }
  }
}
