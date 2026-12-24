import 'package:dio/dio.dart';

import '../api/token_store.dart';

class Membership {
  const Membership({required this.schoolId, required this.schoolName, required this.role});

  factory Membership.fromJson(Map<String, Object?> json) => Membership(
        schoolId: json['school_id'] as String,
        schoolName: json['school_name'] as String,
        role: json['role'] as String,
      );

  final String schoolId;
  final String schoolName;
  final String role;

  Map<String, Object?> toJson() => {'school_id': schoolId, 'school_name': schoolName, 'role': role};

  @override
  bool operator ==(Object other) => other is Membership && other.schoolId == schoolId && other.role == role;

  @override
  int get hashCode => Object.hash(schoolId, role);
}

/// An organisation (a group of schools) the person supervises.
class Organization {
  const Organization({required this.id, required this.name});
  factory Organization.fromJson(Map<String, Object?> json) => Organization(id: json['id'] as String, name: json['name'] as String);
  final String id;
  final String name;
  Map<String, Object?> toJson() => {'id': id, 'name': name};
}

class Profile {
  const Profile({required this.userId, required this.displayName, required this.memberships, this.isPlatformAdmin = false, this.organizations = const []});

  factory Profile.fromJson(Map<String, Object?> json) => Profile(
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        memberships: [for (final m in json['memberships'] as List) Membership.fromJson((m as Map).cast())],
        isPlatformAdmin: json['is_platform_admin'] == true,
        // Older saved profiles have none.
        organizations: [for (final o in (json['organizations'] as List? ?? const [])) Organization.fromJson((o as Map).cast())],
      );

  final String userId;
  final String displayName;
  final List<Membership> memberships;

  /// Runs the platform itself (creates schools, switches services); the server checks it on every call.
  final bool isPlatformAdmin;
  final List<Organization> organizations;

  Map<String, Object?> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'memberships': [for (final m in memberships) m.toJson()],
        'is_platform_admin': isPlatformAdmin,
        'organizations': [for (final o in organizations) o.toJson()],
      };
}

class AuthSession {
  const AuthSession({required this.tokens, required this.profile});
  final TokenPair tokens;
  final Profile profile;
}

enum AuthError { invalidCredentials, throttled, invalidCode, offline, updateRequired, server, otherUserPending }

class AuthFailure implements Exception {
  const AuthFailure(this.error);
  final AuthError error;

  @override
  String toString() => 'AuthFailure: ${error.name}';
}

abstract interface class AuthApi {
  Future<AuthSession> login(String phone, String password);
  Future<AuthSession> redeemLinkCode({required String code, required String phone, required String password, required String displayName});
  Future<AuthSession> redeemSetupCode({required String code, required String phone, required String password});
  Future<void> logout(String refreshToken);
}

class HttpAuthApi implements AuthApi {
  const HttpAuthApi(this.dio);
  final Dio dio;

  @override
  Future<AuthSession> login(String phone, String password) =>
      _session('/auth/login', {'phone': phone, 'password': password});

  @override
  Future<AuthSession> redeemLinkCode({required String code, required String phone, required String password, required String displayName}) =>
      _session('/auth/link-code/redeem', {'code': code, 'phone': phone, 'password': password, 'display_name': displayName});

  @override
  Future<AuthSession> redeemSetupCode({required String code, required String phone, required String password}) =>
      _session('/auth/setup-code/redeem', {'code': code, 'phone': phone, 'password': password});

  @override
  Future<void> logout(String refreshToken) =>
      _call(() => dio.post<void>('/auth/logout', data: {'refresh_token': refreshToken}));

  Future<AuthSession> _session(String path, Map<String, Object?> body) => _call(() async {
        final data = (await dio.post<Map<String, Object?>>(path, data: body)).data!;
        final user = (data['user'] as Map).cast<String, Object?>();
        return AuthSession(
          tokens: TokenPair(accessToken: data['access_token'] as String, refreshToken: data['refresh_token'] as String),
          profile: Profile(
            userId: user['id'] as String,
            displayName: user['display_name'] as String,
            memberships: [for (final m in data['memberships'] as List) Membership.fromJson((m as Map).cast())],
            isPlatformAdmin: user['is_platform_admin'] == true,
            organizations: [for (final o in (data['organizations'] as List? ?? const [])) Organization.fromJson((o as Map).cast())],
          ),
        );
      });

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw AuthFailure(switch (e.response?.statusCode) {
        null => AuthError.offline,
        401 => AuthError.invalidCredentials,
        404 => AuthError.invalidCode,
        426 => AuthError.updateRequired,
        429 => AuthError.throttled,
        _ => AuthError.server,
      });
    }
  }
}
