import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_api.dart';
import '../../core/auth/session_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'auth_widgets.dart';
import 'qr_scanner.dart';

enum CredentialsMode { login, guardianLink, setupCode }

/// Sign in, guardian link code and teacher setup code: one form, three modes.
class CredentialsScreen extends ConsumerStatefulWidget {
  const CredentialsScreen({super.key, required this.mode, required this.onMode, this.expired = false});

  final CredentialsMode mode;
  final ValueChanged<CredentialsMode> onMode;
  final bool expired;

  @override
  ConsumerState<CredentialsScreen> createState() => _CredentialsScreenState();
}

class _CredentialsScreenState extends ConsumerState<CredentialsScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  AuthError? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_code, _name, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = ref.read(sessionProvider.notifier);
    final phone = _phone.text.trim();
    final password = _password.text;
    try {
      switch (widget.mode) {
        case CredentialsMode.login:
          await session.signIn(phone, password);
        case CredentialsMode.guardianLink:
          await session.linkGuardian(code: _code.text.trim(), phone: phone, password: password, displayName: _name.text.trim());
        case CredentialsMode.setupCode:
          await session.activate(code: _code.text.trim(), phone: phone, password: password);
      }
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.error);
    } catch (_) {
      if (mounted) setState(() => _error = AuthError.server);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final login = widget.mode == CredentialsMode.login;
    final guardian = widget.mode == CredentialsMode.guardianLink;

    String? required(String? v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null;

    Widget field(
      String key,
      TextEditingController controller,
      String label, {
      bool obscure = false,
      bool ltr = false,
      TextInputType? keyboard,
      String? Function(String?)? validator,
      List<String>? hints,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            key: Key(key),
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            autofillHints: hints,
            textDirection: ltr ? TextDirection.ltr : null,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: label),
            validator: validator ?? required,
          ),
        );

    return AuthScaffold(
      children: [
        Text(
          switch (widget.mode) {
            CredentialsMode.login => l10n.appTitle,
            CredentialsMode.guardianLink => l10n.guardianLinkTitle,
            CredentialsMode.setupCode => l10n.setupCodeTitle,
          },
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          switch (widget.mode) {
            CredentialsMode.login => l10n.loginSubtitle,
            CredentialsMode.guardianLink => l10n.guardianLinkHint,
            CredentialsMode.setupCode => l10n.setupCodeHint,
          },
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        if (widget.expired && _error == null) ...[
          Text(l10n.sessionExpired, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.warning)),
          const SizedBox(height: 12),
        ],
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                if (!login) field('code', _code, guardian ? l10n.linkCodeLabel : l10n.setupCodeLabel, ltr: true),
                if (guardian && ref.watch(qrScannerProvider) != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton.icon(
                      key: const Key('scan-qr'),
                      onPressed: () async {
                        final scanned = await ref.read(qrScannerProvider)!(context);
                        if (scanned != null && scanned.trim().isNotEmpty) _code.text = scanned.trim();
                      },
                      icon: const Icon(Icons.qr_code_scanner),
                      label: Text(l10n.scanQrButton),
                    ),
                  ),
                if (guardian) field('name', _name, l10n.fullNameLabel),
                field('phone', _phone, l10n.phoneLabel,
                    ltr: true, keyboard: TextInputType.phone, hints: const [AutofillHints.telephoneNumber]),
                field(
                  'password',
                  _password,
                  login ? l10n.passwordLabel : l10n.newPasswordLabel,
                  obscure: true,
                  ltr: true,
                  validator: (v) => required(v) ?? (!login && v!.length < 8 ? l10n.passwordTooShort : null),
                ),
                if (!login)
                  field('confirm', _confirm, l10n.confirmPasswordLabel,
                      obscure: true, ltr: true, validator: (v) => v == _password.text ? null : l10n.passwordMismatch),
              ],
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(authMessage(l10n, _error!), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
          ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(switch (widget.mode) {
                  CredentialsMode.login => l10n.loginButton,
                  CredentialsMode.guardianLink => l10n.linkButton,
                  CredentialsMode.setupCode => l10n.activateButton,
                }),
        ),
        const SizedBox(height: 12),
        if (login) ...[
          OutlinedButton(
            onPressed: () => widget.onMode(CredentialsMode.guardianLink),
            child: Text(l10n.guardianEntryButton),
          ),
          TextButton(
            onPressed: () => widget.onMode(CredentialsMode.setupCode),
            child: Text(l10n.teacherSetupButton),
          ),
        ] else
          TextButton(
            onPressed: () => widget.onMode(CredentialsMode.login),
            child: Text(l10n.backToLoginButton),
          ),
      ],
    );
  }
}
