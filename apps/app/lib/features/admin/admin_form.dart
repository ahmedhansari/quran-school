import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// One field of an admin form: free text, or a choice when [choices] is given.
class FormItem {
  const FormItem(this.key, this.label, {this.choices, this.initial = '', this.required = true, this.number = false, this.ltr = false, this.pattern, this.patternError});

  final String key;
  final String label;
  final Map<String, String>? choices;
  final String initial;
  final bool required;
  final bool number;
  final bool ltr;
  final RegExp? pattern;
  final String? patternError;
}

/// Returns the values, or null when the dialog was dismissed.
Future<Map<String, String>?> showAdminForm(BuildContext context, String title, List<FormItem> items) =>
    showDialog<Map<String, String>>(context: context, builder: (_) => _AdminForm(title: title, items: items));

class _AdminForm extends StatefulWidget {
  const _AdminForm({required this.title, required this.items});
  final String title;
  final List<FormItem> items;

  @override
  State<_AdminForm> createState() => _AdminFormState();
}

class _AdminFormState extends State<_AdminForm> {
  final _form = GlobalKey<FormState>();
  late final _values = {
    for (final i in widget.items) i.key: i.initial.isEmpty && i.choices != null && i.required ? i.choices!.keys.firstOrNull ?? '' : i.initial,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String? check(FormItem item, String? value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return item.required ? l10n.requiredField : null;
      return item.pattern != null && !item.pattern!.hasMatch(text) ? item.patternError : null;
    }

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in widget.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: item.choices == null
                        ? TextFormField(
                            key: Key('field_${item.key}'),
                            initialValue: item.initial,
                            keyboardType: item.number ? TextInputType.number : null,
                            textDirection: item.ltr ? TextDirection.ltr : null,
                            decoration: InputDecoration(labelText: item.label),
                            validator: (v) => check(item, v),
                            onChanged: (v) => _values[item.key] = v,
                          )
                        : DropdownButtonFormField<String>(
                            key: Key('field_${item.key}'),
                            initialValue: _values[item.key]!.isEmpty ? null : _values[item.key],
                            isExpanded: true,
                            decoration: InputDecoration(labelText: item.label),
                            validator: (v) => check(item, v),
                            items: [for (final c in item.choices!.entries) DropdownMenuItem(value: c.key, child: Text(c.value))],
                            onChanged: (v) => _values[item.key] = v ?? '',
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancelButton)),
        FilledButton(
          key: const Key('form_save'),
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, {for (final e in _values.entries) e.key: e.value.trim()});
            }
          },
          child: Text(l10n.saveButton),
        ),
      ],
    );
  }
}

Future<bool> confirmAction(BuildContext context, String title, String message) async {
  final l10n = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancelButton)),
            FilledButton(key: const Key('confirm_yes'), onPressed: () => Navigator.pop(context, true), child: Text(l10n.confirmButton)),
          ],
        ),
      ) ??
      false;
}

/// A one-time code; the server keeps only its hash, so this is the only time it can be read.
Future<void> showCode(BuildContext context, String? code) {
  final l10n = AppLocalizations.of(context)!;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l10n.codeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (code != null) SelectableText(code, textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.headlineMedium),
          Text(code == null ? l10n.noCodeExisting : l10n.codeOnce, textAlign: TextAlign.center),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.closeButton))],
    ),
  );
}
