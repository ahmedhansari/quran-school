import 'package:dio/dio.dart';

import 'api_error.dart';
import 'update_required_state.dart';

/// Intercepts HTTP `426` (`APP_UPDATE_REQUIRED`) and maps unified error envelopes.
class AppVersionInterceptor extends Interceptor {
  AppVersionInterceptor({required this.onUpdateRequired});

  final void Function(UpdateRequiredState state) onUpdateRequired;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final apiError = ApiException.fromDioException(err);
    if (apiError.isUpdateRequired) {
      onUpdateRequired(UpdateRequiredState(message: apiError.message));
    }
    handler.next(err.copyWith(error: apiError));
  }
}
