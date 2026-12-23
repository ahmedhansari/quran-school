import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_api.dart';
import '../../l10n/app_localizations.dart';

/// Centered, scrollable column shared by the sign-in screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.children, this.logo = true});
  final List<Widget> children;
  final bool logo;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (logo) ...[
                      Image.asset('assets/images/logo_app_mark.png', height: 96),
                      const SizedBox(height: 12),
                    ],
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

String authMessage(AppLocalizations l10n, AuthError error) => switch (error) {
      AuthError.invalidCredentials => l10n.authInvalidCredentials,
      AuthError.throttled => l10n.authThrottled,
      AuthError.invalidCode => l10n.authInvalidCode,
      AuthError.offline => l10n.authOffline,
      AuthError.updateRequired => l10n.authUpdateRequired,
      AuthError.server => l10n.authServerError,
      AuthError.otherUserPending => l10n.authOtherUserPending,
    };

String roleName(AppLocalizations l10n, String role) => switch (role) {
      'teacher' => l10n.roleTeacher,
      'guardian' => l10n.roleGuardian,
      'school_admin' => l10n.roleSchoolAdmin,
      'supervisor' => l10n.roleSupervisor,
      _ => l10n.roleStudent,
    };
