import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/auth_api.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';

import 'fake_auth.dart';

void main() {
  late Device device;
  late ProviderContainer container;

  SessionController controller() => container.read(sessionProvider.notifier);
  SessionState state() => container.read(sessionProvider);

  Future<void> launch({bool web = false}) async {
    container = device.container(web: web);
    addTearDown(container.dispose);
    await controller().restored;
  }

  Future<void> signInTeacher() async {
    await controller().signIn('0912345678', 'password-1');
    await controller().setPin('1234');
  }

  Future<void> record() => EventRecorder(device.db)
      .attendance(studentId: 's', halaqaId: 'h', sessionDate: '2026-12-23', status: 'present');

  setUp(() => device = Device());
  tearDown(() => device.db.close());

  test('a fresh install is signed out', () async {
    await launch();
    expect(state(), isA<SignedOut>());
    expect(container.read(activeSchoolIdProvider), isNull);
  });

  test('a teacher signs in, sets a PIN, and the school becomes active', () async {
    await launch();
    await controller().signIn('0912345678', 'password-1');
    expect(state(), isA<NeedsPin>());
    expect(container.read(activeSchoolIdProvider), isNull, reason: 'no sync before the PIN is set');
    await controller().setPin('1234');
    expect(state(), isA<Ready>());
    expect(container.read(activeSchoolIdProvider), 'school-1');
    expect(await device.tokens.readRefreshToken(), 'refresh');
  });

  test('after a restart the PIN opens the app without a connection', () async {
    await launch();
    await signInTeacher();
    device.api.failure = const AuthFailure(AuthError.offline);
    await launch();
    expect(state(), isA<Locked>());
    expect(container.read(activeSchoolIdProvider), isNull);
    expect(await controller().unlock('0000'), isFalse);
    expect(await controller().unlock('1234'), isTrue);
    expect(container.read(activeSchoolIdProvider), 'school-1');
  });

  test('five wrong PINs, even across restarts, ask for the password again and keep unsent records', () async {
    await launch();
    await signInTeacher();
    await record();
    await launch();
    for (var i = 0; i < 3; i++) {
      await controller().unlock('0000');
    }
    await launch();
    await controller().unlock('0000');
    await controller().unlock('0000');
    expect(state(), isA<SignedOut>());
    expect(await device.tokens.readRefreshToken(), isNull);
    expect(await device.db.pendingCount(), 1);
    await launch();
    expect(state(), isA<SignedOut>());
  });

  test('a person with two roles chooses one', () async {
    await launch();
    device.api.result = sessionOf(const [teacherAt, guardianAt]);
    await controller().signIn('0912345678', 'password-1');
    expect(state(), isA<ChoosingRole>());
    await controller().choose(guardianAt);
    await controller().setPin('1234');
    expect((state() as Ready).membership, guardianAt);
  });

  test('web asks for no PIN and keeps nothing', () async {
    await launch(web: true);
    await controller().signIn('0912345678', 'password-1');
    expect(state(), isA<Ready>());
    expect(device.values.isEmpty, isTrue);
  });

  test('wrong password leaves the person signed out and reports why', () async {
    await launch();
    device.api.failure = const AuthFailure(AuthError.invalidCredentials);
    await expectLater(controller().signIn('0912345678', 'x'), throwsA(isA<AuthFailure>()));
    expect(state(), isA<SignedOut>());
  });

  test('sign out wipes the device, after asking when records are unsent', () async {
    await launch();
    await signInTeacher();
    await record();
    expect(await controller().signOut(), 1, reason: 'reports what would be lost and does nothing');
    expect(state(), isA<Ready>());
    device.api.logoutFails = true;
    expect(await controller().signOut(discardPending: true), 0);
    expect(state(), isA<SignedOut>());
    expect(device.api.calls, contains('logout refresh'));
    expect(await device.db.pendingCount(), 0);
    expect(await device.tokens.readRefreshToken(), isNull);
    expect(device.values.isEmpty, isTrue);
  });

  test('an expired session keeps the records, and only their owner may sign in over them', () async {
    await launch();
    await signInTeacher();
    await record();
    await controller().expire();
    expect((state() as SignedOut).expired, isTrue);
    expect(await device.db.pendingCount(), 1);

    device.api.result = sessionOf(const [teacherAt], userId: 'someone-else');
    await expectLater(
      controller().signIn('0920000000', 'password-1'),
      throwsA(isA<AuthFailure>().having((f) => f.error, 'error', AuthError.otherUserPending)),
    );
    expect(state(), isA<SignedOut>());

    device.api.result = sessionOf(const [teacherAt]);
    await controller().signIn('0912345678', 'password-1');
    expect(await device.db.pendingCount(), 1);
  });

  test("another person's cached students are removed when nothing is unsent", () async {
    await launch();
    await signInTeacher();
    await device.db.setSyncValue('cursor', 'old');
    await controller().expire();
    device.api.result = sessionOf(const [teacherAt], userId: 'someone-else');
    await controller().signIn('0920000000', 'password-1');
    expect(await device.db.syncValue('cursor'), isNull);
  });
}
