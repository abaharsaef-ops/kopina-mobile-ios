
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('Halaman login KOPINA tampil', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('KOPINA'), findsOneWidget);
    expect(find.text('Nomor Anggota'), findsOneWidget);
    expect(find.text('PIN'), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });
}
