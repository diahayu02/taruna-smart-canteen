
import 'package:flutter_test/flutter_test.dart';
import 'package:app/main.dart';

void main() {
  testWidgets('Taruna Smart Canteen berhasil dibuka', (WidgetTester tester) async {
    await tester.pumpWidget(const TarunaSmartCanteen());

    expect(find.text('TARUNA'), findsOneWidget);
    expect(find.text('Smart Canteen'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Akun'), findsOneWidget);
  });
}
