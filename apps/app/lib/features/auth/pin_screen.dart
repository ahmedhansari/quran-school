import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/session_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'auth_widgets.dart';

/// Creates the PIN (entered twice) or asks for it.
class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, required this.create});
  final bool create;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  String _entry = '';
  String? _first;
  String? _error;
  bool _busy = false;

  Future<void> _press(String digit) async {
    if (_busy || _entry.length == 4) return;
    setState(() {
      _entry += digit;
      _error = null;
    });
    if (_entry.length < 4) return;

    final l10n = AppLocalizations.of(context)!;
    final session = ref.read(sessionProvider.notifier);
    final pin = _entry;
    String? error;
    _busy = true;
    if (!widget.create) {
      if (!await session.unlock(pin)) error = l10n.pinWrong;
    } else if (_first == null) {
      _first = pin;
    } else if (_first == pin) {
      await session.setPin(pin);
    } else {
      _first = null;
      error = l10n.pinMismatch;
    }
    _busy = false;
    if (!mounted) return;
    setState(() {
      _entry = '';
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;

    Widget key(String digit) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: OutlinedButton(
              key: Key('pin-$digit'),
              onPressed: () => _press(digit),
              child: Text(digit, style: text.titleLarge),
            ),
          ),
        );

    return AuthScaffold(
      logo: !widget.create,
      children: [
        Text(
          !widget.create ? l10n.pinLockTitle : (_first == null ? l10n.pinSetupTitle : l10n.pinConfirmTitle),
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        if (widget.create) Text(l10n.pinSetupHint, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(i < _entry.length ? Icons.circle : Icons.circle_outlined, size: 16, color: AppColors.primary),
              ),
          ],
        ),
        SizedBox(
          height: 32,
          child: Text(_error ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
        ),
        // A keypad reads left to right in Arabic too.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
                Row(children: [for (final d in row) key(d)]),
              Row(
                children: [
                  const Expanded(child: SizedBox()),
                  key('0'),
                  Expanded(
                    child: TextButton(
                      onPressed: () => setState(() {
                        if (_entry.isNotEmpty) _entry = _entry.substring(0, _entry.length - 1);
                      }),
                      child: Text(l10n.pinDelete),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!widget.create)
          TextButton(
            onPressed: () => ref.read(sessionProvider.notifier).expire(),
            child: Text(l10n.usePasswordButton),
          ),
      ],
    );
  }
}
