import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';

/// PLACEHOLDER for a tab that a later step builds.
class TabPlaceholderPage extends StatelessWidget {
  const TabPlaceholderPage({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(message: message),
    );
  }
}
