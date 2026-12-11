import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_expense/core/network/api_client.dart';
import 'package:smart_expense/core/network/token_store.dart';
import 'package:smart_expense/features/auth/repositories/auth_repository.dart';
import 'package:smart_expense/features/auth/viewmodels/auth_view_model.dart';
import 'package:smart_expense/features/dashboard/views/dashboard_screen.dart';
import 'package:smart_expense/features/expenses/repositories/demo_expense_repository.dart';
import 'package:smart_expense/features/expenses/viewmodels/expense_view_model.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add an expense from the dashboard', (tester) async {
    final auth = AuthViewModel(
      AuthRepository(ApiClient(), const TokenStore()),
    )..loginDemo();
    final repository = DemoExpenseRepository();
    final expenses = ExpenseViewModel(
      demoRepository: repository,
      apiRepository: repository,
      demo: true,
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: expenses),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'Integration lunch',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount (MAD)'),
      '67',
    );
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();
    expect(find.text('Integration lunch'), findsOneWidget);
    expenses.dispose();
  });
}
