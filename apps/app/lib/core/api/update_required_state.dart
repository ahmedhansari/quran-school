import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State emitted when the backend responds with HTTP `426 APP_UPDATE_REQUIRED`.
class UpdateRequiredState {
  const UpdateRequiredState({this.message});

  final String? message;
}

class UpdateRequiredNotifier extends Notifier<UpdateRequiredState?> {
  @override
  UpdateRequiredState? build() => null;

  void requireUpdate(UpdateRequiredState updateState) {
    state = updateState;
  }

  void clear() {
    state = null;
  }
}

final appUpdateRequiredProvider =
    NotifierProvider<UpdateRequiredNotifier, UpdateRequiredState?>(
  UpdateRequiredNotifier.new,
);
