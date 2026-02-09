/**
 * Transaction Routes
 */

const express = require('express');
const { body, query, validationResult } = require('express-validator');
const { authenticate } = require('../middleware/auth');
const paymentService = require('../services/payment.service');

const router = express.Router();

// Validation middleware
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({
      success: false,
      error: { message: 'Donnees invalides', details: errors.array() },
    });
  }
  next();
};

/**
 * POST /api/transactions/qr-payment
 * Create a QR code payment transaction
 */
router.post('/qr-payment', authenticate, [
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  body('merchantCode').notEmpty().withMessage('Code marchand requis'),
  validate,
], async (req, res, next) => {
  try {
    const transaction = await paymentService.createQrPayment({
      userId: req.user.id,
      amount: req.body.amount,
      merchantCode: req.body.merchantCode,
      description: req.body.description,
    });

    res.status(201).json({
      success: true,
      data: { transaction },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/:id/pay/mobile-money
 * Process mobile money payment for a transaction
 */
router.post('/:id/pay/mobile-money', authenticate, [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await paymentService.processMobileMoneyPayment({
      transactionId: req.params.id,
      phone: req.body.phone,
      provider: req.body.provider,
    });

    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/:id/pay/card
 * Process card payment for a transaction
 */
router.post('/:id/pay/card', authenticate, [
  body('cardNumber').notEmpty(),
  body('cvv').notEmpty(),
  body('expiryMonth').notEmpty(),
  body('expiryYear').notEmpty(),
  validate,
], async (req, res, next) => {
  try {
    const result = await paymentService.processCardPayment({
      transactionId: req.params.id,
      cardDetails: {
        number: req.body.cardNumber,
        cvv: req.body.cvv,
        expiryMonth: req.body.expiryMonth,
        expiryYear: req.body.expiryYear,
      },
      email: req.body.email,
    });

    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/:id/pay/flutterwave
 * Initialize Flutterwave payment (redirect method)
 */
router.post('/:id/pay/flutterwave', authenticate, async (req, res, next) => {
  try {
    const result = await paymentService.initializeFlutterwavePayment({
      transactionId: req.params.id,
      paymentMethod: req.body.paymentMethod,
      email: req.body.email,
      phone: req.body.phone,
    });

    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/transactions/:id/verify
 * Verify payment status
 */
router.get('/:id/verify', authenticate, async (req, res, next) => {
  try {
    const result = await paymentService.verifyFlutterwavePayment(req.params.id);
    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/transactions/:id
 * Get transaction by ID
 */
router.get('/:id', authenticate, async (req, res, next) => {
  try {
    const transaction = await paymentService.getTransaction(req.params.id);

    if (!transaction) {
      return res.status(404).json({
        success: false,
        error: { message: 'Transaction non trouvee' },
      });
    }

    // Check ownership
    if (transaction.userId !== req.user.id && req.user.role !== 'ADMIN') {
      return res.status(403).json({
        success: false,
        error: { message: 'Acces non autorise' },
      });
    }

    res.json({
      success: true,
      data: { transaction },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/transactions
 * Get user's transactions
 */
router.get('/', authenticate, [
  query('page').optional().isInt({ min: 1 }),
  query('limit').optional().isInt({ min: 1, max: 100 }),
  validate,
], async (req, res, next) => {
  try {
    const result = await paymentService.getUserTransactions(req.user.id, {
      page: parseInt(req.query.page) || 1,
      limit: parseInt(req.query.limit) || 20,
      status: req.query.status,
      type: req.query.type,
    });

    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/:id/cancel
 * Cancel a pending transaction
 */
router.post('/:id/cancel', authenticate, async (req, res, next) => {
  try {
    const transaction = await paymentService.cancelTransaction(
      req.params.id,
      req.user.id
    );

    res.json({
      success: true,
      data: { transaction },
      message: 'Transaction annulee',
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
