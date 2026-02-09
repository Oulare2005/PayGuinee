/**
 * Exchange Rate Routes
 */

const express = require('express');
const exchangeRateService = require('../services/exchangeRate.service');
const { authenticate, requireAdmin } = require('../middleware/auth');

const router = express.Router();

/**
 * GET /api/exchange-rates
 * Get all exchange rates (public)
 */
router.get('/', async (req, res, next) => {
  try {
    const rates = await exchangeRateService.getAllRates();
    res.json({
      success: true,
      data: { rates },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/exchange-rates/convert
 * Convert amount between currencies
 */
router.get('/convert', async (req, res, next) => {
  try {
    const { amount, from, to } = req.query;

    if (!amount || !from || !to) {
      return res.status(400).json({
        success: false,
        error: { message: 'Parametres manquants: amount, from, to' },
      });
    }

    const converted = await exchangeRateService.convert(
      parseFloat(amount),
      from.toUpperCase(),
      to.toUpperCase()
    );

    res.json({
      success: true,
      data: {
        originalAmount: parseFloat(amount),
        originalCurrency: from.toUpperCase(),
        convertedAmount: converted,
        convertedCurrency: to.toUpperCase(),
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/exchange-rates/update
 * Fetch and update live rates (admin only)
 */
router.post('/update', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const rates = await exchangeRateService.fetchLiveRates();
    await exchangeRateService.updateRates(rates);

    res.json({
      success: true,
      message: 'Taux mis a jour',
      data: { rates },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/exchange-rates/:currency
 * Set manual rate (admin only)
 */
router.put('/:currency', authenticate, requireAdmin, async (req, res, next) => {
  try {
    const { rate } = req.body;
    const currency = req.params.currency.toUpperCase();

    if (!rate || rate <= 0) {
      return res.status(400).json({
        success: false,
        error: { message: 'Taux invalide' },
      });
    }

    await exchangeRateService.setRate(currency, 'GNF', rate);

    res.json({
      success: true,
      message: `Taux ${currency}/GNF defini a ${rate}`,
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
