import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/form_utils.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/choice_field.dart';
import 'tax_rate.dart';
import 'tax_rates_repository.dart';

final taxRatesRepositoryProvider = Provider<TaxRatesRepository>(
  (ref) => TaxRatesRepository(ref.watch(apiClientProvider)),
);

/// All tax rates of the current organization. Reloads when the organization
/// changes. Call ref.invalidate(taxRatesProvider) after create, edit or delete.
final taxRatesProvider = FutureProvider<List<TaxRate>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(taxRatesRepositoryProvider).list();
});

/// The same list as drop-down options, e.g. "VAT (16.5%)".
final taxRateChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(taxRatesProvider)
      .whenData(
        (rates) => [
          for (final r in rates) Choice(r.id, '${r.name} (${numberText(r.rate)}%)'),
        ],
      ),
);
