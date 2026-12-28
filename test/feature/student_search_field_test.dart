import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_search_field.dart';

import '../support/harness.dart';

void main() {
  testWidgets('a name is looked for while typing, a code when it is sent', (
    tester,
  ) async {
    final names = <String>[];
    final codes = <String>[];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpScreen(
      tester,
      StudentSearchField(
        controller: controller,
        onName: names.add,
        onCode: codes.add,
      ),
    );
    final field = find.byType(TextField);

    await tester.enterText(field, 'أنس');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(names, ['أنس']);
    expect(codes, isEmpty);

    await tester.enterText(field, 'stu-anas0001 ');
    expect(names, ['أنس'], reason: 'half a code is not a name');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(codes, ['stu-anas0001']);
  });
}
