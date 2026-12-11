import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_expense/core/network/api_client.dart';
import 'package:smart_expense/core/network/token_store.dart';
import 'package:smart_expense/features/auth/repositories/auth_repository.dart';
import 'package:smart_expense/features/auth/viewmodels/auth_view_model.dart';
import 'package:smart_expense/features/auth/views/auth_screen.dart';

void main() {
  testWidgets('sign-in screen offers a clearly labeled synthetic demo', (
    tester,
  ) async {
    final api = ApiClient(tokenStore: const TokenStore());
    final auth = AuthViewModel(AuthRepository(api, const TokenStore()));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    expect(find.text('Your money, in focus'), findsOneWidget);
    expect(find.text('Explore demo account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
