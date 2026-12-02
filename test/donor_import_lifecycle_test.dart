import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/donor_import.dart';

void main() {
  testWidgets('donor review can close and reopen with active text fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DonorImportPage()));
    await tester.enterText(find.byType(TextField), '[{"name":"Test entry","bloodGroup":"O+","candidatePhones":[]}]');
    await tester.tap(find.text('Load for individual review'));
    await tester.pumpAndSettle();
    for (var i=0; i<2; i++) {
      await tester.tap(find.text('Test entry'));
      await tester.pumpAndSettle();
      final name=find.widgetWithText(TextFormField, 'Confirmed name');
      await tester.ensureVisible(name);
      await tester.enterText(name, 'Test entry');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
}
