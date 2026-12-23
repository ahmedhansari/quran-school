import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/auth_api.dart';
import 'package:quran_school_app/core/auth/secure_values.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';

const teacherAt = Membership(schoolId: 'school-1', schoolName: 'مدرسة النور', role: 'teacher');
const guardianAt = Membership(schoolId: 'school-2', schoolName: 'مدرسة الهدى', role: 'guardian');

AuthSession sessionOf(List<Membership> memberships, {String userId = 'u-1'}) => AuthSession(
      tokens: const TokenPair(accessToken: 'access', refreshToken: 'refresh'),
      profile: Profile(userId: userId, displayName: 'سالم', memberships: memberships),
    );

class FakeAuthApi implements AuthApi {
  AuthSession result = sessionOf(const [teacherAt]);
  AuthFailure? failure;
  final calls = <String>[];
  bool logoutFails = false;

  Future<AuthSession> _answer(String call) async {
    calls.add(call);
    if (failure != null) throw failure!;
    return result;
  }

  @override
  Future<AuthSession> login(String phone, String password) => _answer('login $phone $password');

  @override
  Future<AuthSession> redeemLinkCode({required String code, required String phone, required String password, required String displayName}) =>
      _answer('link $code $phone $password $displayName');

  @override
  Future<AuthSession> redeemSetupCode({required String code, required String phone, required String password}) =>
      _answer('setup $code $phone $password');

  @override
  Future<void> logout(String refreshToken) async {
    calls.add('logout $refreshToken');
    if (logoutFails) throw const AuthFailure(AuthError.offline);
  }
}

/// Everything one installation keeps between launches.
class Device {
  final api = FakeAuthApi();
  final tokens = MemoryTokenStore();
  final values = MemorySecureValues();
  final db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));

  ProviderContainer container({bool web = false}) => ProviderContainer(overrides: overrides(web: web));

  List<Override> overrides({bool web = false}) => [
        isWebProvider.overrideWithValue(web),
        authApiProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(tokens),
        secureValuesProvider.overrideWithValue(values),
        localDatabaseProvider.overrideWith((ref) => web ? null : db),
      ];
}
