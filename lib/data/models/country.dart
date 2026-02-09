/// Modele pour les pays supportes pour les transferts internationaux
class Country {
  final String code; // ISO 3166-1 alpha-2 (FR, US, etc.)
  final String name;
  final String nameFr;
  final String flag; // Emoji flag
  final String currency;
  final String currencySymbol;
  final String phonePrefix;
  final List<String> mobileMoneyProviders;
  final bool canSend;
  final bool canReceive;

  const Country({
    required this.code,
    required this.name,
    required this.nameFr,
    required this.flag,
    required this.currency,
    required this.currencySymbol,
    required this.phonePrefix,
    this.mobileMoneyProviders = const [],
    this.canSend = true,
    this.canReceive = true,
  });

  /// Pays supportes pour les transferts internationaux
  static const List<Country> supportedCountries = [
    // Guinee (pays d'origine)
    Country(
      code: 'GN',
      name: 'Guinea',
      nameFr: 'Guinee',
      flag: '🇬🇳',
      currency: 'GNF',
      currencySymbol: 'GNF',
      phonePrefix: '+224',
      mobileMoneyProviders: ['Orange Money', 'MTN MoMo'],
    ),

    // Europe
    Country(
      code: 'FR',
      name: 'France',
      nameFr: 'France',
      flag: '🇫🇷',
      currency: 'EUR',
      currencySymbol: '€',
      phonePrefix: '+33',
      mobileMoneyProviders: ['Orange Money', 'Wave'],
    ),
    Country(
      code: 'BE',
      name: 'Belgium',
      nameFr: 'Belgique',
      flag: '🇧🇪',
      currency: 'EUR',
      currencySymbol: '€',
      phonePrefix: '+32',
      mobileMoneyProviders: ['Wave'],
    ),
    Country(
      code: 'DE',
      name: 'Germany',
      nameFr: 'Allemagne',
      flag: '🇩🇪',
      currency: 'EUR',
      currencySymbol: '€',
      phonePrefix: '+49',
      mobileMoneyProviders: ['Wave'],
    ),
    Country(
      code: 'ES',
      name: 'Spain',
      nameFr: 'Espagne',
      flag: '🇪🇸',
      currency: 'EUR',
      currencySymbol: '€',
      phonePrefix: '+34',
      mobileMoneyProviders: ['Wave'],
    ),
    Country(
      code: 'IT',
      name: 'Italy',
      nameFr: 'Italie',
      flag: '🇮🇹',
      currency: 'EUR',
      currencySymbol: '€',
      phonePrefix: '+39',
      mobileMoneyProviders: ['Wave'],
    ),
    Country(
      code: 'GB',
      name: 'United Kingdom',
      nameFr: 'Royaume-Uni',
      flag: '🇬🇧',
      currency: 'GBP',
      currencySymbol: '£',
      phonePrefix: '+44',
      mobileMoneyProviders: ['Wave', 'WorldRemit'],
    ),
    Country(
      code: 'CH',
      name: 'Switzerland',
      nameFr: 'Suisse',
      flag: '🇨🇭',
      currency: 'CHF',
      currencySymbol: 'CHF',
      phonePrefix: '+41',
      mobileMoneyProviders: ['Wave'],
    ),

    // Amerique du Nord
    Country(
      code: 'US',
      name: 'United States',
      nameFr: 'Etats-Unis',
      flag: '🇺🇸',
      currency: 'USD',
      currencySymbol: '\$',
      phonePrefix: '+1',
      mobileMoneyProviders: ['Wave', 'WorldRemit', 'Remitly'],
    ),
    Country(
      code: 'CA',
      name: 'Canada',
      nameFr: 'Canada',
      flag: '🇨🇦',
      currency: 'CAD',
      currencySymbol: 'CA\$',
      phonePrefix: '+1',
      mobileMoneyProviders: ['Wave', 'WorldRemit'],
    ),

    // Afrique de l'Ouest (bonus)
    Country(
      code: 'SN',
      name: 'Senegal',
      nameFr: 'Senegal',
      flag: '🇸🇳',
      currency: 'XOF',
      currencySymbol: 'CFA',
      phonePrefix: '+221',
      mobileMoneyProviders: ['Orange Money', 'Wave', 'Free Money'],
    ),
    Country(
      code: 'CI',
      name: 'Ivory Coast',
      nameFr: 'Cote d\'Ivoire',
      flag: '🇨🇮',
      currency: 'XOF',
      currencySymbol: 'CFA',
      phonePrefix: '+225',
      mobileMoneyProviders: ['Orange Money', 'MTN MoMo', 'Wave'],
    ),
    Country(
      code: 'ML',
      name: 'Mali',
      nameFr: 'Mali',
      flag: '🇲🇱',
      currency: 'XOF',
      currencySymbol: 'CFA',
      phonePrefix: '+223',
      mobileMoneyProviders: ['Orange Money', 'Wave'],
    ),
  ];

  /// Obtenir un pays par son code
  static Country? getByCode(String code) {
    try {
      return supportedCountries.firstWhere(
        (c) => c.code.toUpperCase() == code.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Pays ou on peut envoyer depuis la Guinee
  static List<Country> get sendDestinations {
    return supportedCountries.where((c) => c.code != 'GN' && c.canReceive).toList();
  }

  /// Pays d'ou on peut recevoir en Guinee
  static List<Country> get receiveOrigins {
    return supportedCountries.where((c) => c.code != 'GN' && c.canSend).toList();
  }
}
