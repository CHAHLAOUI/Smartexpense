import '../../../core/network/api_client.dart';
import '../models/expense.dart';
import 'expense_repository.dart';

class ApiExpenseRepository implements ExpenseRepository {
  ApiExpenseRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Expense>> list() async {
    final response = await _api.dio.get('/expenses');
    final rows = response.data['items'] as List<dynamic>;
    return rows
        .map((row) => Expense.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> create(Expense expense) async =>
      _api.dio.post('/expenses', data: expense.toJson());
  @override
  Future<void> update(Expense expense) async =>
      _api.dio.put('/expenses/${expense.id}', data: expense.toJson());
  @override
  Future<void> delete(String id) async => _api.dio.delete('/expenses/$id');
}
