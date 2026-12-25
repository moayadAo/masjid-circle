import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/storage/hive_key.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/model/auth_response_model.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

import '../support/harness.dart';

AccessContext _with(List<String> features, {int circles = 0}) => AccessContext(
  features: {for (final f in features) f: true},
  circlesCount: circles,
);

void main() {
  test('only an explicit true is allowed', () {
    final access = AccessContext.fromAuthData({
      'abilities': {'yes': true, 'no': false, 'odd': 1, 'empty': null},
      'features': [],
    });
    expect(access.can('yes'), isTrue);
    for (final key in ['no', 'odd', 'empty', 'missing']) {
      expect(access.can(key), isFalse, reason: key);
    }
    expect(access.hasFeature('anything'), isFalse);
  });

  test('login without an active cycle is readable', () {
    final json = fixture('login_main_teacher');
    (json['data'] as Map)['active_cycle'] = null;
    final login = AuthResponseModel.fromJson(json);
    expect(login.access.cycleId, isNull);
    expect(login.access.hasActiveCycle, isFalse);
    expect(login.user.id, isPositive);
  });

  test('access survives saving, and garbage means no access', () {
    expect(AccessContext.decode(teacherAccess.encode()), teacherAccess);
    expect(AccessContext.decode('{broken'), AccessContext.none);
    expect(AccessContext.decode(null), AccessContext.none);
  });

  group('home screen', () {
    // The server's real answers for each default role.
    final roles = {
      'login_main_teacher': Routes.myCircles,
      'login_assistant': Routes.myCircles,
      'login_attendance_officer': Routes.myCircles,
      'login_examiner': Routes.examinerHome,
    };
    roles.forEach((name, home) {
      test('$name → $home', () {
        final login = AuthResponseModel.fromJson(fixture(name));
        expect(RouteAccess.homeFor(login.access), home);
      });
    });

    test('helping in a circle is enough to open the circles', () {
      final helper = _with(['mobile_helper_recitation']);
      expect(RouteAccess.homeFor(helper), Routes.myCircles);
      expect(RouteAccess.allows(Routes.helperCircle, helper), isTrue);
      expect(
        RouteAccess.allows(Routes.helperCircle, _with(['mobile_attendance'])),
        isFalse,
      );
    });

    final cases = {
      Routes.myCircles: _with(['mobile_attendance', 'mobile_examiner']),
      Routes.examinerHome: _with([
        'mobile_examiner',
        'mobile_my_circles',
        'mobile_recitation',
      ]),
      Routes.generalRecitation: _with(['mobile_recitation']),
      Routes.noAccess: AccessContext.none,
    };
    cases.forEach((home, access) {
      test('custom role → $home', () {
        expect(RouteAccess.homeFor(access), home);
      });
    });

    test('an examiner who also teaches a circle starts at the circles', () {
      final access = _with([
        'mobile_examiner',
        'mobile_my_circles',
      ], circles: 1);
      expect(RouteAccess.homeFor(access), Routes.myCircles);
      expect(RouteAccess.hasExaminerArea(access), isTrue);
    });
  });

  group('guard', () {
    String? go(String route, AccessContext access, {bool signedIn = true}) =>
        RouteAccess.redirect(
          routePattern: route,
          signedIn: signedIn,
          access: access,
        );

    test('signed out users only reach login', () {
      expect(
        go(Routes.myCircles, teacherAccess, signedIn: false),
        Routes.login,
      );
      expect(go(Routes.login, teacherAccess, signedIn: false), isNull);
      expect(go(Routes.splash, teacherAccess, signedIn: false), isNull);
    });

    test('a missing feature sends the user home', () {
      expect(go(Routes.examinerHome, teacherAccess), Routes.myCircles);
      expect(go(Routes.juzExamForm, teacherAccess), Routes.myCircles);
      expect(go(Routes.circleDetails, examinerAccess), Routes.examinerHome);
      expect(go(Routes.recitationForm, teacherAccess), isNull);
      expect(go(Routes.juzExamForm, examinerAccess), isNull);
    });

    test('no access stays on its page and never loops', () {
      expect(go(Routes.noAccess, AccessContext.none), isNull);
      expect(go(Routes.myCircles, AccessContext.none), Routes.noAccess);
      expect(go(Routes.noAccess, teacherAccess), Routes.myCircles);
      for (final access in [
        teacherAccess,
        examinerAccess,
        AccessContext.none,
        _with(['mobile_recitation']),
      ]) {
        expect(go(RouteAccess.homeFor(access), access), isNull);
      }
    });
  });

  group('UserSession', () {
    test('keeps the session between launches and clears all of it', () async {
      final hive = useFakeSession();
      hive.values[HiveKey.userRole] = 'main'; // left by version 1.5.1
      await signIn();
      await UserSession.init();
      expect(UserSession.token, 'tok');
      expect(UserSession.userId, 2);
      expect(UserSession.can('can_take_attendance'), isTrue);
      expect(UserSession.cycleId, 2);

      await UserSession.clear();
      expect(hive.values, isEmpty);
      expect(UserSession.isSignedIn, isFalse);
      expect(UserSession.can('can_take_attendance'), isFalse);
    });

    test('a session saved by the previous version still opens', () async {
      final hive = useFakeSession();
      hive.values.addAll({'token': 'old', 'cycle_id': 5, 'role': 'main'});
      await UserSession.init();
      expect(UserSession.isSignedIn, isTrue);
      expect(UserSession.access, AccessContext.none);
    });
  });
}
