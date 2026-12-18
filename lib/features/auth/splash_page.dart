import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/nt_logo.dart';
import 'auth_controller.dart';

/// Shown while the saved session is checked at app start.
/// If the server cannot be reached, shows the error with Retry.
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final failed = auth.hasError && !auth.isLoading;
    return Scaffold(
      body: failed
          ? ErrorView(
              message: friendlyError(auth.error!),
              onRetry: () => ref.invalidate(authControllerProvider),
            )
          : const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NtLogo(width: 160),
                  SizedBox(height: NtSpace.s5),
                  CircularProgressIndicator(),
                ],
              ),
            ),
    );
  }
}
