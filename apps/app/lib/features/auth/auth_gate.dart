import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/session_controller.dart';
import '../../l10n/app_localizations.dart';
import 'auth_widgets.dart';
import 'credentials_screen.dart';
import 'home_screen.dart';
import 'pin_screen.dart';

/// Shows the screen that matches the session.
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  CredentialsMode _mode = CredentialsMode.login;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.listen(sessionProvider, (_, next) {
      if (next is! SignedOut) _mode = CredentialsMode.login;
    });
    return switch (ref.watch(sessionProvider)) {
      Restoring() => const Scaffold(body: Center(child: CircularProgressIndicator())),
      SignedOut(:final expired) => CredentialsScreen(
          key: ValueKey(_mode),
          mode: _mode,
          expired: expired,
          onMode: (mode) => setState(() => _mode = mode),
        ),
      ChoosingRole(:final profile) => AuthScaffold(
          children: [
            Text(l10n.rolePickerTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            for (final m in profile.memberships)
              Card(
                child: ListTile(
                  title: Text(roleName(l10n, m.role)),
                  subtitle: Text(m.schoolName),
                  onTap: () => ref.read(sessionProvider.notifier).choose(m),
                ),
              ),
          ],
        ),
      NeedsPin() => const PinScreen(key: ValueKey('create'), create: true),
      Locked() => const PinScreen(key: ValueKey('lock'), create: false),
      final Ready ready => HomeScreen(session: ready),
    };
  }
}
