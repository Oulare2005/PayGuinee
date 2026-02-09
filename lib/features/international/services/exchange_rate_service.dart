/// Service de gestion des taux de change
/// Note: Les taux sont approximatifs et doivent etre mis a jour regulierement
class ExchangeRateService {
  // Taux de change par rapport au GNF (Franc Guineen)
  // 1 unite de devise = X GNF
  static const Map<String, double> _ratesInGnf = {
    'GNF': 1.0,
    'EUR': 9350.0,    // 1 EUR = ~9350 GNF
    'USD': 8600.0,    // 1 USD = ~8600 GNF
    'GBP': 10900.0,   // 1 GBP = ~10900 GNF
    'CHF': 9700.0,    // 1 CHF = ~9700 GNF
    'CAD': 6300.0,    // 1 CAD = ~6300 GNF
    'XOF': 14.25,     // 1 XOF = ~14.25 GNF (CFA)
  };

  // Frais de transfert en pourcentage selon le corridor
  static const Map<String, double> _feeRates = {
    'GN_FR': 0.02,   // Guinee -> France: 2%
    'GN_BE': 0.02,   // Guinee -> Belgique: 2%
    'GN_DE': 0.025,  // Guinee -> Allemagne: 2.5%
    'GN_ES': 0.025,  // Guinee -> Espagne: 2.5%
    'GN_IT': 0.025,  // Guinee -> Italie: 2.5%
    'GN_GB': 0.03,   // Guinee -> UK: 3%
    'GN_CH': 0.03,   // Guinee -> Suisse: 3%
    'GN_US': 0.035,  // Guinee -> USA: 3.5%
    'GN_CA': 0.035,  // Guinee -> Canada: 3.5%
    'GN_SN': 0.015,  // Guinee -> Senegal: 1.5%
    'GN_CI': 0.015,  // Guinee -> Cote d'Ivoire: 1.5%
    'GN_ML': 0.015,  // Guinee -> Mali: 1.5%
    'FR_GN': 0.015,  // France -> Guinee: 1.5%
    'BE_GN': 0.015,  // Belgique -> Guinee: 1.5%
    'DE_GN': 0.02,   // Allemagne -> Guinee: 2%
    'ES_GN': 0.02,   // Espagne -> Guinee: 2%
    'IT_GN': 0.02,   // Italie -> Guinee: 2%
    'GB_GN': 0.02,   // UK -> Guinee: 2%
    'CH_GN': 0.02,   // Suisse -> Guinee: 2%
    'US_GN': 0.025,  // USA -> Guinee: 2.5%
    'CA_GN': 0.025,  // Canada -> Guinee: 2.5%
    'SN_GN': 0.01,   // Senegal -> Guinee: 1%
    'CI_GN': 0.01,   // Cote d'Ivoire -> Guinee: 1%
    'ML_GN': 0.01,   // Mali -> Guinee: 1%
  };

  // Frais minimum en GNF
  static const int _minFeeGnf = 5000;

  // Montants min/max en GNF
  static const int minAmountGnf = 10000;      // 10,000 GNF min
  static const int maxAmountGnf = 50000000;   // 50,000,000 GNF max

  /// Obtenir le taux de change entre deux devises
  static double getExchangeRate(String fromCurrency, String toCurrency) {
    final fromRate = _ratesInGnf[fromCurrency.toUpperCase()] ?? 1.0;
    final toRate = _ratesInGnf[toCurrency.toUpperCase()] ?? 1.0;
    return fromRate / toRate;
  }

  /// Convertir un montant
  static double convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
  }) {
    final rate = getExchangeRate(fromCurrency, toCurrency);
    return amount * rate;
  }

  /// Calculer les frais de transfert
  static double calculateFees({
    required double amount,
    required String fromCountry,
    required String toCountry,
    required String currency,
  }) {
    final corridor = '${fromCountry}_$toCountry';
    final feeRate = _feeRates[corridor] ?? 0.03; // 3% par defaut

    double fees = amount * feeRate;

    // Convertir les frais minimum en devise source si necessaire
    double minFee = _minFeeGnf.toDouble();
    if (currency != 'GNF') {
      minFee = convert(
        amount: _minFeeGnf.toDouble(),
        fromCurrency: 'GNF',
        toCurrency: currency,
      );
    }

    // Appliquer le minimum
    if (fees < minFee) {
      fees = minFee;
    }

    return fees;
  }

  /// Calculer le montant total (montant + frais)
  static double calculateTotal({
    required double amount,
    required String fromCountry,
    required String toCountry,
    required String currency,
  }) {
    final fees = calculateFees(
      amount: amount,
      fromCountry: fromCountry,
      toCountry: toCountry,
      currency: currency,
    );
    return amount + fees;
  }

  /// Obtenir une estimation complete du transfert
  static TransferEstimate estimate({
    required double amountToSend,
    required String fromCountry,
    required String fromCurrency,
    required String toCountry,
    required String toCurrency,
  }) {
    final fees = calculateFees(
      amount: amountToSend,
      fromCountry: fromCountry,
      toCountry: toCountry,
      currency: fromCurrency,
    );

    final exchangeRate = getExchangeRate(fromCurrency, toCurrency);
    final amountReceived = amountToSend * exchangeRate;
    final total = amountToSend + fees;

    return TransferEstimate(
      amountSent: amountToSend,
      currencySent: fromCurrency,
      fees: fees,
      total: total,
      exchangeRate: exchangeRate,
      amountReceived: amountReceived,
      currencyReceived: toCurrency,
    );
  }

  /// Formater un montant avec devise
  static String formatAmount(double amount, String currency) {
    final symbols = {
      'EUR': '€',
      'USD': '\$',
      'GBP': '£',
      'CHF': 'CHF ',
      'CAD': 'CA\$',
      'GNF': '',
      'XOF': '',
    };

    final symbol = symbols[currency] ?? '';
    final suffix = (currency == 'GNF' || currency == 'XOF') ? ' $currency' : '';

    // Formater avec separateurs de milliers
    final parts = amount.toStringAsFixed(currency == 'GNF' ? 0 : 2).split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );

    if (parts.length > 1 && currency != 'GNF') {
      return '$symbol$intPart,${parts[1]}$suffix';
    }
    return '$symbol$intPart$suffix';
  }
}

/// Estimation d'un transfert
class TransferEstimate {
  final double amountSent;
  final String currencySent;
  final double fees;
  final double total;
  final double exchangeRate;
  final double amountReceived;
  final String currencyReceived;

  TransferEstimate({
    required this.amountSent,
    required this.currencySent,
    required this.fees,
    required this.total,
    required this.exchangeRate,
    required this.amountReceived,
    required this.currencyReceived,
  });
}
