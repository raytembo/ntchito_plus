import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_controller.dart';
import '../config.dart';
import '../session/session.dart';
import 'api_client.dart';

/// The one ApiClient. A 401 anywhere (except sign-in) ends the session,
/// and the router then sends the user to the sign-in screen.
final apiClientProvider = Provider<ApiClient>((ref) {
  final session = ref.read(sessionProvider);
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    token: () => session.token,
    organizationId: () => session.organizationId,
    onUnauthorized: () =>
        unawaited(ref.read(authControllerProvider.notifier).expireSession()),
  );
});
