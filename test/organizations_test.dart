import 'package:flutter_test/flutter_test.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/features/auth/auth_repository.dart';
import 'package:ntchito_plus/features/organizations/create_organization_page.dart';

void main() {
  group('suggestSlug', () {
    test('lower-cases and joins words with dashes', () {
      expect(suggestSlug('Acme Traders Ltd'), 'acme-traders-ltd');
    });
    test('drops punctuation and trims dashes', () {
      expect(suggestSlug("  Chikondi's Shop! "), 'chikondi-s-shop');
    });
    test('empty name gives empty slug', () {
      expect(suggestSlug(''), '');
    });
  });

  group('MeResult', () {
    test('reads the user and organizations with roles', () {
      final me = MeResult.fromJson({
        'user': {
          'id': 'u1',
          'email': 'ray@example.mw',
          'full_name': 'Ray Tembo',
        },
        'organizations': [
          {
            'id': 'o1',
            'name': 'Acme Traders',
            'slug': 'acme-traders',
            'base_currency': 'MWK',
            'role': 'owner',
          },
        ],
      });
      expect(me.user.fullName, 'Ray Tembo');
      expect(me.user.phone, isNull);
      expect(me.organizations.single.roleLabel, 'Owner');
    });

    test('a user with no organizations gets an empty list', () {
      final me = MeResult.fromJson({
        'user': {'id': 'u1', 'email': 'a@b.mw', 'full_name': 'A B'},
        'organizations': null,
      });
      expect(me.organizations, isEmpty);
    });
  });

  group('roles', () {
    test('owner, admin and staff can write; viewer cannot', () {
      expect(roleCanWrite('owner'), isTrue);
      expect(roleCanWrite('admin'), isTrue);
      expect(roleCanWrite('staff'), isTrue);
      expect(roleCanWrite('viewer'), isFalse);
      expect(roleCanWrite(null), isFalse);
    });
    test('only owner and admin can administer', () {
      expect(roleCanAdmin('owner'), isTrue);
      expect(roleCanAdmin('admin'), isTrue);
      expect(roleCanAdmin('staff'), isFalse);
      expect(roleCanAdmin('viewer'), isFalse);
    });
  });
}
