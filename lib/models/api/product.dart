import '../../core/config/app_config.dart';
import '../../core/utils/json.dart';
import '../../core/utils/money.dart';

/// A purchasable product (FULL_CLASS / SUBJECT) with prices.
class Product {
  const Product({
    required this.id,
    required this.type,
    required this.format,
    required this.title,
    this.isActive = true,
    this.gradeId,
    this.subjectId,
    this.chapterId,
    this.accessDays = 365,
    this.prices = const [],
    this.resolvedPrice,
  });

  final String id;
  final String type; // FULL_CLASS | SUBJECT
  final String format; // RECORDED | LIVE_AND_RECORDED
  final String title;
  final bool isActive;
  final String? gradeId;
  final String? subjectId;
  final String? chapterId;
  final int accessDays;
  final List<ProductPrice> prices;

  /// The backend's own resolved primary price for whoever fetched this
  /// product (catalog.service.ts's singular `price` field) — already an
  /// exact region+currency match for the caller, or absent if none exists.
  /// Prefer this over [priceFor]; see [resolveDisplayPrice].
  final ProductPrice? resolvedPrice;

  bool get isRecorded => format == 'RECORDED';
  bool get isLive => format == 'LIVE_AND_RECORDED';

  /// Resolve the price for an EXACT region+currency match only.
  ///
  /// No IN/INR fallback, no `prices.first` — a miss returns `null` ("price
  /// unavailable for this region"), mirroring the backend's own resolver
  /// (PricingService.resolvePrice / flatten-price.ts's pickPrimaryPrice).
  /// Callers must never receive a different region's price silently.
  ProductPrice? priceFor({
    String region = AppConfig.defaultRegion,
    String currency = AppConfig.defaultCurrency,
  }) {
    for (final p in prices) {
      if (p.region == region && p.currency == currency) return p;
    }
    return null;
  }

  /// Preferred way to get a display price for a specific visitor:
  ///   1. the backend's own [resolvedPrice] when present — it was already
  ///      resolved server-side for exactly this request, so it's always an
  ///      exact match for the caller;
  ///   2. otherwise, an exact local match via [priceFor] using the given
  ///      region/currency;
  ///   3. otherwise `null` — never invent, convert, or substitute a price.
  ProductPrice? resolveDisplayPrice({
    required String region,
    required String currency,
  }) {
    return resolvedPrice ?? priceFor(region: region, currency: currency);
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final priceJson = json['price'];
    return Product(
      id: Json.str(json['id']),
      type: Json.str(json['type'], 'FULL_CLASS'),
      format: Json.str(json['format'], 'RECORDED'),
      title: Json.str(json['title']),
      isActive: Json.boolVal(json['isActive'], true),
      gradeId: Json.strOrNull(json['gradeId']),
      subjectId: Json.strOrNull(json['subjectId']),
      chapterId: Json.strOrNull(json['chapterId']),
      accessDays: Json.intVal(json['accessDays'], 365),
      prices: Json.list(json['prices']).map(ProductPrice.fromJson).toList(),
      resolvedPrice: priceJson is Map<String, dynamic>
          ? ProductPrice.fromJson(priceJson)
          : null,
    );
  }
}

/// One region/currency price for a product (amounts in minor units).
class ProductPrice {
  const ProductPrice({
    required this.region,
    required this.currency,
    required this.amountCents,
    this.compareAtCents,
    this.stripePriceId,
  });

  final String region;
  final String currency;
  final int amountCents;
  final int? compareAtCents;
  final String? stripePriceId;

  String get displayPrice => Money.formatCents(amountCents, currency);
  String? get displayCompareAt => compareAtCents == null
      ? null
      : Money.formatCents(compareAtCents!, currency);

  factory ProductPrice.fromJson(Map<String, dynamic> json) {
    return ProductPrice(
      region: Json.str(json['region'], 'IN'),
      currency: Json.str(json['currency'], 'INR'),
      amountCents: Json.intVal(json['amountCents']),
      compareAtCents: Json.intOrNull(json['compareAtCents']),
      stripePriceId: Json.strOrNull(json['stripePriceId']),
    );
  }
}
