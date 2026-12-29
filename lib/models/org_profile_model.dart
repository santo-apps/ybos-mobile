import 'json_helpers.dart';

class OrgProfileModel {
  const OrgProfileModel({
    required this.name,
    this.legalName = '',
    this.tagline = '',
    this.logoUrl,
    this.primaryColor,
    this.currency = 'USD',
    this.currencySymbol = '\$',
    this.locale = 'en_US',
    this.timezone = 'UTC',
    this.email = '',
    this.phone = '',
    this.website = '',
    this.address = '',
    this.raw = const {},
  });

  final String name;
  final String legalName;
  final String tagline;
  final String? logoUrl;
  final String? primaryColor;
  final String currency;
  final String currencySymbol;
  final String locale;
  final String timezone;
  final String email;
  final String phone;
  final String website;
  final String address;
  final Map<String, dynamic> raw;

  factory OrgProfileModel.defaults() => const OrgProfileModel(
        name: 'YBOS',
        tagline: 'Yaandu Business Operating System',
      );

  factory OrgProfileModel.fromJson(Map<String, dynamic> json) {
    final rawCurrency = JsonHelpers.asString(
      json,
      ['baseCurrency', 'currency', 'defaultCurrency', 'currencyCode'],
      fallback: 'USD',
    );
    final currencyCode = rawCurrency.split(' ').first.trim();
    final parenMatch = RegExp(r'\(([^)]+)\)').firstMatch(rawCurrency);
    final extractedSymbol = parenMatch?.group(1)?.trim();

    return OrgProfileModel(
      name: JsonHelpers.asString(
        json,
        ['name', 'orgName', 'companyName', 'organizationName'],
        fallback: 'YBOS',
      ),
      legalName: JsonHelpers.asString(json, ['legalName', 'registeredName', 'companyName']),
      tagline: JsonHelpers.asString(
        json,
        ['tagline', 'industry', 'subtitle', 'description'],
        fallback: 'Yaandu Business Operating System',
      ),
      logoUrl: JsonHelpers.asNullableString(json, ['logoUrl', 'logo', 'brandLogo']),
      primaryColor:
          JsonHelpers.asNullableString(json, ['primaryColor', 'brandColor', 'themeColor']),
      currency: currencyCode.isNotEmpty ? currencyCode : 'USD',
      currencySymbol: JsonHelpers.asString(
        json,
        ['currencySymbol', 'symbol'],
        fallback: (extractedSymbol != null && extractedSymbol.isNotEmpty)
            ? extractedSymbol
            : _symbolForCurrency(currencyCode),
      ),
      locale: JsonHelpers.asString(json, ['locale', 'defaultLocale'], fallback: 'en_US'),
      timezone: JsonHelpers.asString(json, ['timezone', 'timeZone'], fallback: 'UTC'),
      email: JsonHelpers.asString(json, ['email', 'contactEmail']),
      phone: JsonHelpers.asString(json, ['phone', 'contactPhone']),
      website: JsonHelpers.asString(json, ['website', 'url']),
      address: JsonHelpers.asString(json, ['address', 'hqAddress', 'headquarters']),
      raw: json,
    );
  }

  static String _symbolForCurrency(String code) {
    switch (code.toUpperCase()) {
      case 'INR':
        return '₹';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'JPY':
        return '¥';
      case 'SGD':
        return 'S\$';
      case 'AED':
        return 'AED ';
      default:
        return '\$';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      ...raw,
      'name': name,
      'legalName': legalName,
      'tagline': tagline,
      if (logoUrl != null) 'logoUrl': logoUrl,
      if (primaryColor != null) 'primaryColor': primaryColor,
      'currency': currency,
      'currencySymbol': currencySymbol,
      'locale': locale,
      'timezone': timezone,
      'email': email,
      'phone': phone,
      'website': website,
      'address': address,
    };
  }
}
