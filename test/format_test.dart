import 'package:flutter_test/flutter_test.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name (see pubspec.yaml).
import 'package:ntchito_plus/core/format.dart';

void main() {
  group('Money.format', () {
    test('whole amounts have no decimals', () {
      expect(Money.format(2400000, 'MWK'), 'MWK 2,400,000');
    });
    test('other amounts have two decimals', () {
      expect(Money.format(1250.5, 'MWK'), 'MWK 1,250.50');
    });
    test('zero', () {
      expect(Money.format(0, 'MWK'), 'MWK 0');
    });
  });

  group('Money.compact', () {
    test('millions', () {
      expect(Money.compact(48200000, 'MWK'), 'MWK 48.2M');
    });
    test('thousands', () {
      expect(Money.compact(12500, 'MWK'), 'MWK 12.5K');
    });
    test('billions', () {
      expect(Money.compact(3100000000, 'MWK'), 'MWK 3.1B');
    });
    test('small amounts use the normal format', () {
      expect(Money.compact(950, 'MWK'), 'MWK 950');
    });
  });

  group('Dates', () {
    test('formats an API date', () {
      expect(Dates.formatDate('2026-12-31'), '31 Dec 2026');
    });
    test('round-trips a date for requests', () {
      expect(Dates.toApiDate(Dates.parseDate('2026-12-10')), '2026-12-10');
    });
  });
}
