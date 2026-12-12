import 'package:flutter_test/flutter_test.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/form_utils.dart';

void main() {
  test('emptyToNull turns blank text into null', () {
    expect(emptyToNull('  '), isNull);
    expect(emptyToNull(' 0999 123 456 '), '0999 123 456');
  });

  test('numberText shows whole numbers without .0', () {
    expect(numberText(500000), '500000');
    expect(numberText(1250.5), '1250.5');
  });

  test('validateAmount accepts empty and numbers of 0 or more', () {
    expect(validateAmount(''), isNull);
    expect(validateAmount('1250.50'), isNull);
    expect(validateAmount('-5'), isNotNull);
    expect(validateAmount('abc'), isNotNull);
  });
}
