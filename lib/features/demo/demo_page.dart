import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/nt_logo.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/status_badge.dart';

/// TEMPORARY Step 0 check. Delete this folder and the /demo route afterwards.
/// (It shows two orange items on purpose, to compare normal and highlighted.)
class DemoPage extends StatelessWidget {
  const DemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: const Text('Component demo')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Text('Buttons', style: heading),
          const SizedBox(height: NtSpace.s3),
          PrimaryButton(label: 'Create invoice', onPressed: () {}),
          const SizedBox(height: NtSpace.s3),
          PrimaryButton(label: 'Saving', onPressed: () {}, loading: true),
          const SizedBox(height: NtSpace.s3),
          const PrimaryButton(label: 'Disabled', onPressed: null),
          const SizedBox(height: NtSpace.s3),
          SecondaryButton(label: 'Cancel', onPressed: () {}),
          const SizedBox(height: NtSpace.s5),
          Text('Input in focus', style: heading),
          const SizedBox(height: NtSpace.s3),
          const TextField(
            autofocus: true,
            decoration: InputDecoration(hintText: 'Customer name'),
          ),
          const SizedBox(height: NtSpace.s5),
          Text('Card and stat card', style: heading),
          const SizedBox(height: NtSpace.s3),
          StatCard(
            label: 'Sales this month',
            value: Money.compact(48200000, 'MWK'),
            highlight: true,
          ),
          const SizedBox(height: NtSpace.s3),
          StatCard(label: 'Balance due', value: Money.format(1250.5, 'MWK')),
          const SizedBox(height: NtSpace.s5),
          Text('Status badges', style: heading),
          const SizedBox(height: NtSpace.s3),
          const Wrap(
            spacing: NtSpace.s2,
            runSpacing: NtSpace.s2,
            children: [
              StatusBadge(status: 'draft'),
              StatusBadge(status: 'issued'),
              StatusBadge(status: 'partially_paid'),
              StatusBadge(status: 'paid'),
              StatusBadge(status: 'void'),
            ],
          ),
          const SizedBox(height: NtSpace.s5),
          Text('Logo', style: heading),
          const SizedBox(height: NtSpace.s3),
          _LogoPanel(background: NtColors.white, onDark: false),
          const SizedBox(height: NtSpace.s3),
          _LogoPanel(background: NtColors.ink, onDark: true),
        ],
      ),
    );
  }
}

class _LogoPanel extends StatelessWidget {
  const _LogoPanel({required this.background, required this.onDark});

  final Color background;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(NtRadius.md),
        border: Border.all(color: NtColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Row(
          children: [
            NtLogo(width: 160, onDark: onDark),
            const SizedBox(width: NtSpace.s5),
            NtLogo(width: 32, onDark: onDark),
          ],
        ),
      ),
    );
  }
}
