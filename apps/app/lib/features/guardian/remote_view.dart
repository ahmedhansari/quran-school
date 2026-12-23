import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'guardian_repository.dart';

/// Loading, failure and content of something read from the server.
class RemoteView<T> extends StatelessWidget {
  const RemoteView({super.key, required this.value, required this.onRetry, required this.builder});
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (value.hasError && !value.isLoading) {
      final error = value.error!;
      final message = errorCodeOf(error) == 'FEATURE_DISABLED'
          ? l10n.guardianDisabled
          : error is DioException && error.response == null
              ? l10n.authOffline
              : l10n.loadFailed;
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: Text(l10n.retryButton)),
          ],
        ),
      );
    }
    final data = value.value;
    return data == null
        ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
        : builder(data);
  }
}
