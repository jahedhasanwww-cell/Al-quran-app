import 'package:flutter_test/flutter_test.dart';
import 'package:al_quran_app/main.dart';

void main() {
  testWidgets('HomeScreen displays folders for Quran Majeed, Hifz Quran, and Qibla Compass', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('কুরআন মাজীদ'), findsOneWidget);
    expect(find.text('হিফজ কুরআন'), findsOneWidget);
    expect(find.text('কিবলা কম্পাস'), findsOneWidget);
  });
}
