import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../db/database_providers.dart';
import 'auth_api.dart';
import 'pin_lock.dart';
import 'secure_values.dart';
import '../push/push_service.dart';

export 'auth_api.dart' show Membership, Organization, Profile, AuthSession;

sealed class SessionState {
  const SessionState();
}

class Restoring extends SessionState {
  const Restoring();
}

class SignedOut extends SessionState {
  const SignedOut({this.expired = false});
  final bool expired;
}

class ChoosingRole extends SessionState {
  const ChoosingRole(this.profile);
  final Profile profile;
}

/// Signed in, on a device that has no lock yet.
class NeedsPin extends SessionState {
  const NeedsPin(this.profile, this.membership);
  final Profile profile;
  final Membership? membership;
}

class Locked extends SessionState {
  const Locked(this.profile, this.membership);
  final Profile profile;
  final Membership? membership;
}

class Ready extends SessionState {
  const Ready(this.profile, this.membership);
  final Profile profile;

  /// `null` only for an account that belongs to no school.
  final Membership? membership;
}

final secureValuesProvider = Provider<SecureValues>(
  (ref) => ref.watch(isWebProvider) ? MemorySecureValues() : const KeychainValues(),
);

final authApiProvider = Provider<AuthApi>((ref) => HttpAuthApi(ref.watch(apiClientProvider)));

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  static const _profileKey = 'quran_school_profile';

  /// Completes once the previous session, if any, has been loaded.
  late Future<void> restored;

  @override
  SessionState build() {
    restored = Future(_restore);
    return const Restoring();
  }

  bool get _isWeb => ref.read(isWebProvider);
  SecureValues get _values => ref.read(secureValuesProvider);
  PinLock get _pin => PinLock(_values);

  Future<void> _restore() async {
    try {
      final saved = await _values.read(_profileKey);
      if (saved == null || await ref.read(tokenStoreProvider).readRefreshToken() == null) {
        state = const SignedOut();
        return;
      }
      final json = (jsonDecode(saved) as Map).cast<String, Object?>();
      final profile = Profile.fromJson(json);
      final chosen = json['chosen'] == null ? null : Membership.fromJson((json['chosen'] as Map).cast());
      if (chosen == null && profile.memberships.length > 1) {
        state = ChoosingRole(profile);
      } else {
        state = await _pin.isSet ? Locked(profile, chosen) : NeedsPin(profile, chosen);
      }
    } catch (_) {
      // Unreadable storage must never leave the app stuck on the splash screen.
      state = const SignedOut();
    }
  }

  Future<void> signIn(String phone, String password) =>
      _accept(ref.read(authApiProvider).login(phone, password));

  Future<void> linkGuardian({required String code, required String phone, required String password, required String displayName}) =>
      _accept(ref.read(authApiProvider).redeemLinkCode(code: code, phone: phone, password: password, displayName: displayName));

  Future<void> activate({required String code, required String phone, required String password}) =>
      _accept(ref.read(authApiProvider).redeemSetupCode(code: code, phone: phone, password: password));

  Future<void> _accept(Future<AuthSession> request) async {
    final session = await request;
    final profile = session.profile;
    final db = await ref.read(localDatabaseProvider.future);
    if (db != null) {
      final owner = await db.syncValue('owner_user_id');
      if (owner != null && owner != profile.userId) {
        // One person's unsent records must never be sent under another's name.
        if (await db.pendingCount() > 0) throw const AuthFailure(AuthError.otherUserPending);
        await db.wipeAll();
      }
      await db.setSyncValue('owner_user_id', profile.userId);
    }
    await _pin.clear();
    await ref.read(tokenStoreProvider).saveTokens(session.tokens);
    if (profile.memberships.length > 1) {
      await _save(profile, null);
      state = ChoosingRole(profile);
    } else {
      await choose(profile.memberships.firstOrNull, of: profile);
    }
  }

  Future<void> choose(Membership? membership, {Profile? of}) async {
    final profile = of ?? (state as ChoosingRole).profile;
    await _save(profile, membership);
    state = _isWeb || await _pin.isSet ? Ready(profile, membership) : NeedsPin(profile, membership);
  }

  Future<void> setPin(String pin) async {
    final current = state as NeedsPin;
    await _pin.set(pin);
    state = Ready(current.profile, current.membership);
  }

  Future<bool> unlock(String pin) async {
    final current = state as Locked;
    switch (await _pin.check(pin)) {
      case PinResult.ok:
        state = Ready(current.profile, current.membership);
        return true;
      case PinResult.wrong:
        return false;
      case PinResult.exhausted:
        await expire();
        return false;
    }
  }

  /// The password is needed again. Local data and unsent records stay.
  Future<void> expire() async {
    await ref.read(tokenStoreProvider).clear();
    await _values.delete(_profileKey);
    await _pin.clear();
    state = const SignedOut(expired: true);
  }

  /// The school withdrew this device: everything local goes, unsent records included.
  Future<void> deviceRevoked() async {
    _forgetPush();
    await (await ref.read(localDatabaseProvider.future))?.wipeAll();
    await expire();
  }

  /// Signs out and wipes the device. Returns the number of unsent records when
  /// that stopped it; call again with [discardPending] after the person confirms.
  Future<int> signOut({bool discardPending = false}) async {
    final db = await ref.read(localDatabaseProvider.future);
    if (db != null) {
      final pending = await db.pendingCount();
      if (pending > 0 && !discardPending) return pending;
    }
    final refreshToken = await ref.read(tokenStoreProvider).readRefreshToken();
    if (refreshToken != null) {
      try {
        await ref.read(authApiProvider).logout(refreshToken);
      } on AuthFailure {
        // Offline sign-out still clears the device; the token expires on its own.
      }
    }
    _forgetPush();
    await db?.wipeForSignOut(discardPending: discardPending);
    await ref.read(tokenStoreProvider).clear();
    await _values.delete(_profileKey);
    await _pin.clear();
    state = const SignedOut();
    return 0;
  }

  /// Whoever uses the phone next must not receive this person's notifications, connection or not.
  /// Not awaited: signing out never waits on the phone service.
  void _forgetPush() {
    // Fails only without Firebase or a platform (tests), where there is nothing to forget.
    unawaited(ref.read(pushPlatformProvider).forget().catchError((Object _) {}));
  }

  Future<void> _save(Profile profile, Membership? chosen) async {
    if (_isWeb) return;
    await _values.write(_profileKey, jsonEncode({...profile.toJson(), 'chosen': chosen?.toJson()}));
  }
}
