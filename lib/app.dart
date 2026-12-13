import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme/app_theme.dart';

/// Root widget. Follows the system light/dark setting.
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Ntchito Plus',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // Reduced motion: drop page transitions when the system asks for it.
        if (!MediaQuery.disableAnimationsOf(context)) return child!;
        return Theme(
          data: Theme.of(context)
              .copyWith(pageTransitionsTheme: NtPageTransitions.none),
          child: child!,
        );
      },
    );
  }
}
