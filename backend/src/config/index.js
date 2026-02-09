/**
 * Application Configuration
 */

module.exports = {
  // Server
  port: process.env.PORT || 3000,
  nodeEnv: process.env.NODE_ENV || 'development',
  apiUrl: process.env.API_URL || 'http://localhost:3000',

  // JWT
  jwt: {
    secret: process.env.JWT_SECRET || 'dev-secret-change-in-production',
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '30d',
  },

  // Flutterwave
  flutterwave: {
    publicKey: process.env.FLUTTERWAVE_PUBLIC_KEY,
    secretKey: process.env.FLUTTERWAVE_SECRET_KEY,
    encryptionKey: process.env.FLUTTERWAVE_ENCRYPTION_KEY,
    webhookSecret: process.env.FLUTTERWAVE_WEBHOOK_SECRET,
  },

  // Orange Money Guinea
  orangeMoney: {
    apiUrl: process.env.ORANGE_MONEY_API_URL,
    clientId: process.env.ORANGE_MONEY_CLIENT_ID,
    clientSecret: process.env.ORANGE_MONEY_CLIENT_SECRET,
    merchantKey: process.env.ORANGE_MONEY_MERCHANT_KEY,
  },

  // MTN MoMo Guinea
  mtnMomo: {
    apiUrl: process.env.MTN_MOMO_API_URL,
    apiUser: process.env.MTN_MOMO_API_USER,
    apiKey: process.env.MTN_MOMO_API_KEY,
    subscriptionKey: process.env.MTN_MOMO_SUBSCRIPTION_KEY,
    environment: process.env.MTN_MOMO_ENVIRONMENT || 'sandbox',
  },

  // Exchange Rate
  exchangeRate: {
    apiKey: process.env.EXCHANGE_RATE_API_KEY,
    apiUrl: process.env.EXCHANGE_RATE_API_URL || 'https://api.exchangerate-api.com/v4',
  },

  // SMS
  sms: {
    provider: process.env.SMS_PROVIDER || 'orange',
    apiKey: process.env.SMS_API_KEY,
    senderId: process.env.SMS_SENDER_ID || 'PayGuinee',
  },

  // Business Bank Account
  businessBank: {
    name: process.env.BUSINESS_BANK_NAME,
    account: process.env.BUSINESS_BANK_ACCOUNT,
    iban: process.env.BUSINESS_BANK_IBAN,
    swift: process.env.BUSINESS_BANK_SWIFT,
  },

  // Supported Countries
  countries: {
    GN: { name: 'Guinea', nameFr: 'Guinee', currency: 'GNF', phonePrefix: '+224', flag: '🇬🇳' },
    FR: { name: 'France', nameFr: 'France', currency: 'EUR', phonePrefix: '+33', flag: '🇫🇷' },
    BE: { name: 'Belgium', nameFr: 'Belgique', currency: 'EUR', phonePrefix: '+32', flag: '🇧🇪' },
    DE: { name: 'Germany', nameFr: 'Allemagne', currency: 'EUR', phonePrefix: '+49', flag: '🇩🇪' },
    ES: { name: 'Spain', nameFr: 'Espagne', currency: 'EUR', phonePrefix: '+34', flag: '🇪🇸' },
    IT: { name: 'Italy', nameFr: 'Italie', currency: 'EUR', phonePrefix: '+39', flag: '🇮🇹' },
    GB: { name: 'United Kingdom', nameFr: 'Royaume-Uni', currency: 'GBP', phonePrefix: '+44', flag: '🇬🇧' },
    CH: { name: 'Switzerland', nameFr: 'Suisse', currency: 'CHF', phonePrefix: '+41', flag: '🇨🇭' },
    US: { name: 'United States', nameFr: 'Etats-Unis', currency: 'USD', phonePrefix: '+1', flag: '🇺🇸' },
    CA: { name: 'Canada', nameFr: 'Canada', currency: 'CAD', phonePrefix: '+1', flag: '🇨🇦' },
    SN: { name: 'Senegal', nameFr: 'Senegal', currency: 'XOF', phonePrefix: '+221', flag: '🇸🇳' },
    CI: { name: 'Ivory Coast', nameFr: 'Cote d\'Ivoire', currency: 'XOF', phonePrefix: '+225', flag: '🇨🇮' },
    ML: { name: 'Mali', nameFr: 'Mali', currency: 'XOF', phonePrefix: '+223', flag: '🇲🇱' },
  },

  // Default Exchange Rates (fallback)
  defaultRates: {
    EUR: 9350,    // 1 EUR = 9350 GNF
    USD: 8600,    // 1 USD = 8600 GNF
    GBP: 10900,   // 1 GBP = 10900 GNF
    CHF: 9700,    // 1 CHF = 9700 GNF
    CAD: 6300,    // 1 CAD = 6300 GNF
    XOF: 14.25,   // 1 XOF = 14.25 GNF
  },

  // Fee Configuration (percentage)
  feeRates: {
    // Local payments
    QR_PAYMENT: 0.01, // 1%

    // International - Sending from Guinea
    'GN_FR': 0.02,
    'GN_BE': 0.02,
    'GN_DE': 0.025,
    'GN_ES': 0.025,
    'GN_IT': 0.025,
    'GN_GB': 0.03,
    'GN_CH': 0.03,
    'GN_US': 0.035,
    'GN_CA': 0.035,
    'GN_SN': 0.015,
    'GN_CI': 0.015,
    'GN_ML': 0.015,

    // International - Receiving to Guinea
    'FR_GN': 0.015,
    'BE_GN': 0.015,
    'DE_GN': 0.02,
    'ES_GN': 0.02,
    'IT_GN': 0.02,
    'GB_GN': 0.02,
    'CH_GN': 0.02,
    'US_GN': 0.025,
    'CA_GN': 0.025,
    'SN_GN': 0.01,
    'CI_GN': 0.01,
    'ML_GN': 0.01,
  },

  // Limits
  limits: {
    minTransactionGNF: 1000,
    maxTransactionGNF: 50000000,
    minTransferGNF: 10000,
    maxTransferGNF: 100000000,
    dailyLimitGNF: 500000000,
  },
};
