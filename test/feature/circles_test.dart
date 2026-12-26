import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/recitation/data/student_lookup_repository.dart';
import 'package:masjid_core/error/failure.dart';

import '../support/harness.dart';
import '../support/offline.dart';

void main() {
  late FakePhone phone;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });
  tearDown(() => phone.dispose());

  test('circles are unknown before the first copy, not empty', () async {
    final circles = getIt<CirclesRepository>();
    expect(await circles.watchCircles().first, isNull);

    await circles.refresh();
    final circle = (await circles.watchCircles().first)!.single;
    expect((circle.name, circle.studentsCount), ('حلقة النور', 3));
    expect(circle.lessons.single.label, 'الخميس 16:00');
    expect(await circles.watchStudents(1).first, hasLength(3));
  });

  group('a student card', () {
    StudentLookupRepository lookup() => getIt<StudentLookupRepository>();

    test('is looked up on the phone without a connection', () async {
      await phone.engine.refresh();
      phone.offline = true;
      final found = await lookup().byCode('stu-anas0001');
      final student = found.getOrElse(() => fail('$found'));
      expect((student.studentId, student.circleId, student.cycleId), (1, 1, 2));
      expect(student.studentName, 'أنس الخطيب');
    });

    test('of another circle needs a connection, and says so', () async {
      phone.offline = true;
      final found = await lookup().byCode('STU-X');
      final failure = found.swap().getOrElse(() => fail('$found'));
      expect(failure.message, contains('لا يوجد اتصال'));
    });

    test('the server refuses is not looked up here', () async {
      await phone.engine.refresh();
      phone.answer = (_) async => FakeServer.error(403, 'ليس من طلابك');
      final found = await lookup().byCode('STU-ANAS0001');
      expect(found.swap().getOrElse(() => fail('')), isA<ForbiddenFailure>());
    });
  });
}
