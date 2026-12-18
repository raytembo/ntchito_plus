import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/tokens.dart';

void main() {
  // A release build without an https server address would send passwords over
  // plain http. Say so on screen instead of starting.
  final problem = AppConfig.problem;
  if (problem != null) {
    runApp(_ConfigProblem(message: problem));
    return;
  }
  runApp(const ProviderScope(child: App()));
}

/// Shown only when the build is set up wrongly (see AppConfig.problem).
class _ConfigProblem extends StatelessWidget {
  const _ConfigProblem({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ntchito Plus',
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(NtSpace.s5),
              child: Text(message, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
