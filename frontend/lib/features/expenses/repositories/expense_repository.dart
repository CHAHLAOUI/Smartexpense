import '../models/expense.dart';

abstract interface class ExpenseRepository {
  Future<List<Expense>> list();
  Future<void> create(Expense expense);
  Future<void> update(Expense expense);
  Future<void> delete(String id);
}
