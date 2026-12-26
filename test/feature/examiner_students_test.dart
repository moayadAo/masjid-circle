import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/presentation/cubit/examiner_students_cubit.dart';
import 'package:masjid/feature/examiner/presentation/pages/mosque_students_page.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_actions.dart';

import '../support/harness.dart';
import '../support/offline.dart';

Map<String, dynamic> _student(
  int id,
  String name, {
  String status = 'active',
}) => {
  'id': id,
  'public_code': 'STU-$id',
  'full_name': name,
  'status': status,
  'circle': {'id': 1, 'name': 'حلقة النور'},
};

ResponseBody _page(List<Map<String, dynamic>> students) => FakeServer.json(
  200,
  {'data': students, 'status': true, 'meta': <Object>[]},
);

void main() {
  late FakePhone phone;
  final asked = <Map<String, dynamic>>[];

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn(examinerAccess);
    asked.clear();
    phone = FakePhone()..install();
    phone.answer = (request) async {
      asked.add(request.queryParameters);
      final search = request.queryParameters['search'];
      // The first search is the slow one.
      if (search == 'أ') {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      return _page([_student(1, search as String? ?? 'أنس')]);
    };
  });

  group('the list', () {
    tearDown(() => phone.dispose());

    ExaminerStudentsCubit cubit() =>
        ExaminerStudentsCubit(service: getIt(), typingPause: Duration.zero);

    test('a late answer to an older search is ignored', () async {
      final students = cubit();
      await students.load();
      students.search('أ');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      students.search('أنس الخطيب');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(asked.map((q) => q['search']), [null, 'أ', 'أنس الخطيب']);
      expect(students.state.items!.single.fullName, 'أنس الخطيب');
      await students.close();
    });

    test('typing asks once, for the whole word', () async {
      final students = ExaminerStudentsCubit(
        service: getIt(),
        typingPause: const Duration(milliseconds: 20),
      );
      for (final text in ['ع', 'عم', 'عمر']) {
        students.search(text);
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(asked.map((q) => q['search']), ['عمر']);
      await students.close();
    });

    test('T3: inactive students are asked for only when wanted', () async {
      final students = cubit();
      await students.load();
      expect(asked.last.containsKey('include_inactive'), isFalse);
      expect(asked.last['cycle_id'], 2);
      await students.showInactive(show: true);
      expect(asked.last['include_inactive'], 1);
      await students.close();
    });
  });

  group('screen', () {
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    testWidgets('T3: the switch needs the permission', (tester) async {
      await pumpScreen(tester, const MosqueStudentsPage());
      await settle(tester);
      expect(find.text('أنس'), findsOneWidget);
      expect(find.text('عرض غير النشطين'), findsNothing);

      await during(
        tester,
        () => signIn(
          const AccessContext(
            permissions: ['show archived students'],
            features: {'mobile_examiner': true},
            cycleId: 2,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('عرض غير النشطين'));
      await settle(tester);
      expect(asked.last['include_inactive'], 1);
      await stop(tester);
    });

    Future<void> actions(WidgetTester tester, String status) => pumpScreen(
      tester,
      StudentActions(
        student: ExaminerStudentModel.fromJson(
          _student(1, 'أنس', status: status),
        ),
        access: examinerAccess,
        onExam: (_) {},
      ),
    );

    testWidgets('nothing can be recorded for an inactive student', (
      tester,
    ) async {
      await actions(tester, 'active');
      expect(find.text('تسميع'), findsOneWidget);
      expect(find.text('اختبار'), findsOneWidget);
      await actions(tester, 'archived');
      expect(find.byType(FloatingActionButton), findsNothing);
      await stop(tester);
    });
  });
}
