// Regional pricing fix — covers the exact TEST CASEs from the Store
// regional-pricing bug report: priceFor() must be an exact region+currency
// match only (never IN/INR, never prices.first), resolveDisplayPrice() must
// prefer the backend's own resolved `price`, and SAR must format correctly.
import 'package:flutter_test/flutter_test.dart';
import 'package:gtec_app/models/api/product.dart';
import 'package:gtec_app/core/utils/money.dart';

Product productWith(List<ProductPrice> prices) => Product(
      id: 'p1',
      type: 'SUBJECT',
      format: 'RECORDED',
      title: 'Science',
      prices: prices,
    );

void main() {
  group('Product.priceFor — exact match only, no fallback', () {
    final multi = productWith(const [
      ProductPrice(region: 'IN', currency: 'INR', amountCents: 800000),
      ProductPrice(region: 'AE', currency: 'AED', amountCents: 90000),
      ProductPrice(region: 'SA', currency: 'SAR', amountCents: 45000),
    ]);

    test('CASE 1: India resolves to the exact INR price', () {
      final p = multi.priceFor(region: 'IN', currency: 'INR');
      expect(p?.amountCents, 800000);
    });

    test('CASE 2: UAE resolves to the exact AED price', () {
      final p = multi.priceFor(region: 'AE', currency: 'AED');
      expect(p?.amountCents, 90000);
    });

    test('CASE 3: Saudi resolves to the exact SAR price', () {
      final p = multi.priceFor(region: 'SA', currency: 'SAR');
      expect(p?.amountCents, 45000);
    });

    test(
        'CASE 4: Saudi user sees SAR 450, never INR 8000, AED 900, or prices.first',
        () {
      final p = multi.priceFor(region: 'SA', currency: 'SAR');
      expect(p?.currency, 'SAR');
      expect(p?.amountCents, 45000);
      expect(p?.amountCents, isNot(800000));
      expect(p?.amountCents, isNot(90000));
      // prices.first is the IN/INR row — must not be what's returned.
      expect(p, isNot(same(multi.prices.first)));
    });

    test('CASE 5: missing regional price returns null, never INR', () {
      final inrOnly = productWith(const [
        ProductPrice(region: 'IN', currency: 'INR', amountCents: 800000),
      ]);
      final p = inrOnly.priceFor(region: 'SA', currency: 'SAR');
      expect(p, isNull);
    });

    test('no prices at all returns null (not an exception)', () {
      final empty = productWith(const []);
      expect(empty.priceFor(region: 'SA', currency: 'SAR'), isNull);
    });
  });

  group('Product.resolveDisplayPrice — prefers backend-resolved `price`', () {
    test('uses resolvedPrice (server-resolved) over local prices[] lookup', () {
      final json = {
        'id': 'p1',
        'type': 'SUBJECT',
        'format': 'RECORDED',
        'title': 'Science',
        'price': {'region': 'SA', 'currency': 'SAR', 'amountCents': 45000},
        'prices': [
          {'region': 'IN', 'currency': 'INR', 'amountCents': 800000},
          {'region': 'SA', 'currency': 'SAR', 'amountCents': 45000},
        ],
      };
      final product = Product.fromJson(json);
      final resolved =
          product.resolveDisplayPrice(region: 'SA', currency: 'SAR');
      expect(resolved?.currency, 'SAR');
      expect(resolved?.amountCents, 45000);
    });

    test('falls back to priceFor() when the server sent no `price`', () {
      final json = {
        'id': 'p1',
        'type': 'SUBJECT',
        'format': 'RECORDED',
        'title': 'Science',
        'prices': [
          {'region': 'AE', 'currency': 'AED', 'amountCents': 90000},
        ],
      };
      final product = Product.fromJson(json);
      final resolved =
          product.resolveDisplayPrice(region: 'AE', currency: 'AED');
      expect(resolved?.amountCents, 90000);
    });

    test('returns null when neither resolvedPrice nor an exact match exists',
        () {
      final json = {
        'id': 'p1',
        'type': 'SUBJECT',
        'format': 'RECORDED',
        'title': 'Science',
        'prices': [
          {'region': 'IN', 'currency': 'INR', 'amountCents': 800000},
        ],
      };
      final product = Product.fromJson(json);
      expect(
        product.resolveDisplayPrice(region: 'SA', currency: 'SAR'),
        isNull,
      );
    });
  });

  group('Money.formatCents — SAR display', () {
    test('formats SAR consistently, e.g. "SAR 450"', () {
      expect(Money.formatCents(45000, 'SAR'), 'SAR 450');
    });

    test('does not change existing INR/AED/USD formatting', () {
      expect(Money.formatCents(800000, 'INR'), '₹8,000');
      expect(Money.formatCents(90000, 'AED'), 'د.إ 900');
      expect(Money.formatCents(22000, 'USD'), '\$220');
    });
  });
}
