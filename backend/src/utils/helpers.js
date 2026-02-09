/**
 * Utility Helper Functions
 */

const crypto = require('crypto');
const { v4: uuidv4 } = require('uuid');

/**
 * Generate a unique reference code
 */
const generateReference = (prefix = 'PG') => {
  const timestamp = Date.now().toString(36).toUpperCase();
  const random = crypto.randomBytes(4).toString('hex').toUpperCase();
  return `${prefix}${timestamp}${random}`;
};

/**
 * Generate a pickup code for transfers
 */
const generatePickupCode = () => {
  return crypto.randomBytes(5).toString('hex').toUpperCase();
};

/**
 * Generate a merchant code
 */
const generateMerchantCode = () => {
  const random = crypto.randomBytes(4).toString('hex').toUpperCase();
  return `M${random}`;
};

/**
 * Format phone number to international format
 */
const formatPhoneNumber = (phone, countryCode = 'GN') => {
  // Remove all non-digits
  let cleaned = phone.replace(/\D/g, '');

  // Country prefixes
  const prefixes = {
    GN: '224',
    FR: '33',
    BE: '32',
    DE: '49',
    ES: '34',
    IT: '39',
    GB: '44',
    CH: '41',
    US: '1',
    CA: '1',
    SN: '221',
    CI: '225',
    ML: '223',
  };

  const prefix = prefixes[countryCode] || '224';

  // If already has country code
  if (cleaned.startsWith(prefix)) {
    return `+${cleaned}`;
  }

  // If starts with 0, remove it
  if (cleaned.startsWith('0')) {
    cleaned = cleaned.substring(1);
  }

  return `+${prefix}${cleaned}`;
};

/**
 * Validate Guinea phone number
 */
const isValidGuineaPhone = (phone) => {
  const cleaned = phone.replace(/\D/g, '');

  // Check Orange Money prefixes (620-629)
  const orangeRegex = /^(224)?(62[0-9])\d{6}$/;

  // Check MTN prefixes (660-669)
  const mtnRegex = /^(224)?(66[0-9])\d{6}$/;

  return orangeRegex.test(cleaned) || mtnRegex.test(cleaned);
};

/**
 * Get mobile money provider from phone number
 */
const getMobileProvider = (phone) => {
  const cleaned = phone.replace(/\D/g, '');

  // Remove country code if present
  let localNumber = cleaned;
  if (cleaned.startsWith('224')) {
    localNumber = cleaned.substring(3);
  }

  const prefix = localNumber.substring(0, 3);

  // Orange Money: 620-629
  if (prefix >= '620' && prefix <= '629') {
    return 'ORANGE_MONEY';
  }

  // MTN MoMo: 660-669
  if (prefix >= '660' && prefix <= '669') {
    return 'MTN_MOMO';
  }

  return null;
};

/**
 * Calculate fees for a transaction
 */
const calculateFees = (amount, feeRate, minFee = 0, maxFee = null) => {
  let fees = amount * feeRate;

  if (fees < minFee) {
    fees = minFee;
  }

  if (maxFee && fees > maxFee) {
    fees = maxFee;
  }

  return Math.round(fees);
};

/**
 * Convert amount between currencies
 */
const convertCurrency = (amount, fromCurrency, toCurrency, rates) => {
  if (fromCurrency === toCurrency) {
    return amount;
  }

  // Convert to GNF first (base currency)
  let amountInGnf = amount;
  if (fromCurrency !== 'GNF') {
    const fromRate = rates[fromCurrency] || 1;
    amountInGnf = amount * fromRate;
  }

  // Convert from GNF to target currency
  if (toCurrency === 'GNF') {
    return amountInGnf;
  }

  const toRate = rates[toCurrency] || 1;
  return amountInGnf / toRate;
};

/**
 * Format amount with currency
 */
const formatAmount = (amount, currency) => {
  const symbols = {
    EUR: '€',
    USD: '$',
    GBP: '£',
    CHF: 'CHF ',
    CAD: 'CA$',
    GNF: '',
    XOF: '',
  };

  const symbol = symbols[currency] || '';
  const suffix = (currency === 'GNF' || currency === 'XOF') ? ` ${currency}` : '';

  const formatted = new Intl.NumberFormat('fr-FR', {
    minimumFractionDigits: currency === 'GNF' ? 0 : 2,
    maximumFractionDigits: currency === 'GNF' ? 0 : 2,
  }).format(amount);

  return `${symbol}${formatted}${suffix}`;
};

/**
 * Generate OTP code
 */
const generateOTP = (length = 6) => {
  const digits = '0123456789';
  let otp = '';
  for (let i = 0; i < length; i++) {
    otp += digits[Math.floor(Math.random() * 10)];
  }
  return otp;
};

/**
 * Mask phone number for display
 */
const maskPhone = (phone) => {
  if (!phone || phone.length < 8) return phone;
  const visible = 4;
  return phone.substring(0, 4) + '*'.repeat(phone.length - visible - 2) + phone.substring(phone.length - 2);
};

/**
 * Mask email for display
 */
const maskEmail = (email) => {
  if (!email) return email;
  const [local, domain] = email.split('@');
  const maskedLocal = local.substring(0, 2) + '*'.repeat(Math.max(local.length - 2, 1));
  return `${maskedLocal}@${domain}`;
};

module.exports = {
  generateReference,
  generatePickupCode,
  generateMerchantCode,
  formatPhoneNumber,
  isValidGuineaPhone,
  getMobileProvider,
  calculateFees,
  convertCurrency,
  formatAmount,
  generateOTP,
  maskPhone,
  maskEmail,
};
