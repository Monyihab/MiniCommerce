import 'package:flutter_test/flutter_test.dart';
import 'package:miniecommercecatalog/app/app.dart';

void main() {
  testWidgets('MiniMart app starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const MyShop());

    expect(find.byType(MyShop), findsOneWidget);
  });
}