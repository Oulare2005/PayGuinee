/**
 * Exchange Rate Service
 * Handles currency conversion and rate management
 */

const axios = require('axios');
const { PrismaClient } = require('@prisma/client');
const config = require('../config');

const prisma = new PrismaClient();

class ExchangeRateService {
  constructor() {
    // Cache for exchange rates (5 minutes)
    this.ratesCache = null;
    this.cacheExpiry = null;
    this.cacheDuration = 5 * 60 * 1000; // 5 minutes
  }

  /**
   * Get all exchange rates
   */
  async getRates() {
    // Check cache
    if (this.ratesCache && this.cacheExpiry && Date.now() < this.cacheExpiry) {
      return this.ratesCache;
    }

    try {
      // Try to fetch from database first
      const dbRates = await prisma.exchangeRate.findMany({
        where: { isActive: true },
      });

      if (dbRates.length > 0) {
        const rates = {};
        dbRates.forEach(rate => {
          if (rate.fromCurrency === 'GNF') {
            rates[rate.toCurrency] = 1 / Number(rate.rate);
          } else if (rate.toCurrency === 'GNF') {
            rates[rate.fromCurrency] = Number(rate.rate);
          }
        });

        this.ratesCache = rates;
        this.cacheExpiry = Date.now() + this.cacheDuration;
        return rates;
      }
    } catch (error) {
      console.error('Error fetching rates from DB:', error);
    }

    // Fallback to default rates
    return config.defaultRates;
  }

  /**
   * Get exchange rate between two currencies
   * Returns how much 1 unit of fromCurrency is worth in toCurrency
   */
  getRate(fromCurrency, toCurrency, rates = null) {
    if (fromCurrency === toCurrency) return 1;

    const currentRates = rates || config.defaultRates;

    // If converting FROM GNF
    if (fromCurrency === 'GNF') {
      const toRate = currentRates[toCurrency];
      if (toRate) return 1 / toRate;
    }

    // If converting TO GNF
    if (toCurrency === 'GNF') {
      return currentRates[fromCurrency] || 1;
    }

    // Cross-rate via GNF
    const fromToGnf = currentRates[fromCurrency] || 1;
    const toToGnf = currentRates[toCurrency] || 1;
    return fromToGnf / toToGnf;
  }

  /**
   * Convert amount between currencies
   */
  async convert(amount, fromCurrency, toCurrency) {
    const rates = await this.getRates();
    const rate = this.getRate(fromCurrency, toCurrency, rates);
    return amount * rate;
  }

  /**
   * Fetch live rates from external API
   */
  async fetchLiveRates() {
    if (!config.exchangeRate.apiKey) {
      console.log('No exchange rate API key configured, using default rates');
      return config.defaultRates;
    }

    try {
      const response = await axios.get(
        `${config.exchangeRate.apiUrl}/latest/GNF`,
        {
          headers: { 'apikey': config.exchangeRate.apiKey },
        }
      );

      const data = response.data;
      const rates = {};

      // Convert from API format (1 GNF = X other) to our format (1 other = X GNF)
      Object.entries(data.rates || {}).forEach(([currency, rate]) => {
        if (['EUR', 'USD', 'GBP', 'CHF', 'CAD', 'XOF'].includes(currency)) {
          rates[currency] = 1 / rate;
        }
      });

      return rates;
    } catch (error) {
      console.error('Error fetching live rates:', error);
      return config.defaultRates;
    }
  }

  /**
   * Update rates in database
   */
  async updateRates(rates) {
    const updates = Object.entries(rates).map(([currency, rate]) => {
      return prisma.exchangeRate.upsert({
        where: {
          fromCurrency_toCurrency: {
            fromCurrency: currency,
            toCurrency: 'GNF',
          },
        },
        update: {
          rate,
          updatedAt: new Date(),
        },
        create: {
          fromCurrency: currency,
          toCurrency: 'GNF',
          rate,
          source: 'api',
        },
      });
    });

    await prisma.$transaction(updates);

    // Clear cache
    this.ratesCache = null;
    this.cacheExpiry = null;

    return { message: 'Taux mis a jour avec succes' };
  }

  /**
   * Set a manual rate
   */
  async setRate(fromCurrency, toCurrency, rate) {
    await prisma.exchangeRate.upsert({
      where: {
        fromCurrency_toCurrency: {
          fromCurrency,
          toCurrency,
        },
      },
      update: {
        rate,
        source: 'manual',
        updatedAt: new Date(),
      },
      create: {
        fromCurrency,
        toCurrency,
        rate,
        source: 'manual',
      },
    });

    // Clear cache
    this.ratesCache = null;
    this.cacheExpiry = null;

    return { message: 'Taux defini avec succes' };
  }

  /**
   * Get all rates with full info
   */
  async getAllRates() {
    const rates = await this.getRates();

    return Object.entries(rates).map(([currency, rateToGnf]) => ({
      currency,
      rateToGnf,
      rateFromGnf: 1 / rateToGnf,
      countryInfo: config.countries[
        Object.keys(config.countries).find(
          code => config.countries[code].currency === currency
        )
      ],
    }));
  }
}

module.exports = new ExchangeRateService();
