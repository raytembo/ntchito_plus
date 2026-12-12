import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/tokens.dart';

/// The Ntchito Plus logo, always from the supplied SVG files in assets/logo/.
/// Never retype the name as text. Wordmark when 120 px wide or more, symbol below.
class NtLogo extends StatelessWidget {
  const NtLogo({super.key, this.width = 120, this.onDark});

  final double width;

  /// Force the white (true) or ink (false) variant. Null follows the theme.
  final bool? onDark;

  static const bool assetsReady = true;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    final useSymbol = width < 120;
    final kind = useSymbol ? 'symbol' : 'wordmark';
    final colour = dark ? 'white' : 'ink';

    if (!assetsReady) {
      return Semantics(
        label: 'Ntchito Plus',
        child: SizedBox(
          width: width,
          height: useSymbol ? width : width / 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: NtColors.borderStrong),
              borderRadius: BorderRadius.circular(NtRadius.sm),
            ),
          ),
        ),
      );
    }

    return SvgPicture.asset(
      'assets/logo/ntchito-$kind-$colour.svg',
      width: width,
      semanticsLabel: 'Ntchito Plus',
    );
  }
}
