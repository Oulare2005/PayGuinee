/**
 * Services Routes (Airtime, Bills, etc.)
 */

const express = require('express');
const { body, validationResult } = require('express-validator');
const { authenticate, optionalAuth } = require('../middleware/auth');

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

// ==========================================================================
// AIRTIME (Credit telephone)
// ==========================================================================

/**
 * GET /api/services/airtime/operators
 * Get available mobile operators
 */
router.get('/airtime/operators', (req, res) => {
  res.json({
    success: true,
    data: {
      operators: [
        {
          id: 'orange',
          name: 'Orange',
          prefixes: ['620', '621', '622', '623', '624', '625', '626', '627', '628', '629'],
          logo: 'orange_logo.png',
          color: '#FF6600',
          packages: [
            { id: 'orange_1000', amount: 1000, label: '1 000 GNF' },
            { id: 'orange_2000', amount: 2000, label: '2 000 GNF' },
            { id: 'orange_5000', amount: 5000, label: '5 000 GNF' },
            { id: 'orange_10000', amount: 10000, label: '10 000 GNF' },
            { id: 'orange_20000', amount: 20000, label: '20 000 GNF' },
            { id: 'orange_50000', amount: 50000, label: '50 000 GNF' },
          ],
        },
        {
          id: 'mtn',
          name: 'MTN',
          prefixes: ['660', '661', '662', '663', '664', '665', '666', '667', '668', '669'],
          logo: 'mtn_logo.png',
          color: '#FFCC00',
          packages: [
            { id: 'mtn_1000', amount: 1000, label: '1 000 GNF' },
            { id: 'mtn_2000', amount: 2000, label: '2 000 GNF' },
            { id: 'mtn_5000', amount: 5000, label: '5 000 GNF' },
            { id: 'mtn_10000', amount: 10000, label: '10 000 GNF' },
            { id: 'mtn_20000', amount: 20000, label: '20 000 GNF' },
            { id: 'mtn_50000', amount: 50000, label: '50 000 GNF' },
          ],
        },
      ],
    },
  });
});

/**
 * POST /api/services/airtime/purchase
 * Purchase airtime
 */
router.post('/airtime/purchase', authenticate, [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  body('operator').notEmpty().withMessage('Operateur requis'),
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { phone, operator, amount } = req.body;

    // In production: Call actual airtime API
    // For now, simulate success

    // Create transaction record
    const transactionId = `AIR${Date.now()}`;

    res.json({
      success: true,
      data: {
        transactionId,
        phone,
        operator,
        amount,
        status: 'completed',
        message: `${amount} GNF de credit envoye au ${phone}`,
      },
    });
  } catch (error) {
    next(error);
  }
});

// ==========================================================================
// BILLS (Paiement factures)
// ==========================================================================

/**
 * GET /api/services/bills/providers
 * Get bill payment providers
 */
router.get('/bills/providers', (req, res) => {
  res.json({
    success: true,
    data: {
      providers: [
        {
          id: 'edg',
          name: 'EDG - Electricite',
          category: 'utilities',
          fields: [
            { id: 'meter_number', label: 'Numero compteur', type: 'text', required: true },
            { id: 'customer_id', label: 'Numero client', type: 'text', required: false },
          ],
        },
        {
          id: 'seg',
          name: 'SEG - Eau',
          category: 'utilities',
          fields: [
            { id: 'subscriber_number', label: 'Numero abonne', type: 'text', required: true },
          ],
        },
        {
          id: 'canal',
          name: 'Canal+',
          category: 'tv',
          fields: [
            { id: 'decoder_number', label: 'Numero decodeur', type: 'text', required: true },
          ],
        },
        {
          id: 'startimes',
          name: 'StarTimes',
          category: 'tv',
          fields: [
            { id: 'smartcard', label: 'Numero smart card', type: 'text', required: true },
          ],
        },
        {
          id: 'dstv',
          name: 'DStv',
          category: 'tv',
          fields: [
            { id: 'smartcard', label: 'Numero smart card', type: 'text', required: true },
          ],
        },
      ],
    },
  });
});

/**
 * POST /api/services/bills/lookup
 * Lookup bill details before payment
 */
router.post('/bills/lookup', authenticate, [
  body('providerId').notEmpty().withMessage('Provider requis'),
  body('accountNumber').notEmpty().withMessage('Numero de compte requis'),
  validate,
], async (req, res, next) => {
  try {
    const { providerId, accountNumber } = req.body;

    // In production: Call actual provider API to get bill details
    // For now, return mock data

    res.json({
      success: true,
      data: {
        providerId,
        accountNumber,
        customerName: 'Client PayGuinee',
        amountDue: Math.floor(Math.random() * 500000) + 50000,
        dueDate: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString(),
        status: 'unpaid',
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/services/bills/pay
 * Pay a bill
 */
router.post('/bills/pay', authenticate, [
  body('providerId').notEmpty().withMessage('Provider requis'),
  body('accountNumber').notEmpty().withMessage('Numero de compte requis'),
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { providerId, accountNumber, amount, paymentMethod } = req.body;

    // In production: Process actual bill payment
    // For now, simulate success

    const transactionId = `BILL${Date.now()}`;

    res.json({
      success: true,
      data: {
        transactionId,
        providerId,
        accountNumber,
        amount,
        status: 'completed',
        message: `Paiement de ${amount} GNF effectue avec succes`,
        receiptNumber: `REC${Date.now()}`,
      },
    });
  } catch (error) {
    next(error);
  }
});

// ==========================================================================
// PAYMENT REQUESTS
// ==========================================================================

/**
 * POST /api/services/payment-requests
 * Create a payment request
 */
router.post('/payment-requests', authenticate, [
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { amount, note, recipientPhone } = req.body;

    const requestId = `REQ${Date.now()}`;
    const code = Math.random().toString(36).substring(2, 8).toUpperCase();

    res.json({
      success: true,
      data: {
        id: requestId,
        code,
        amount,
        note,
        recipientPhone,
        status: 'pending',
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString(),
        paymentLink: `https://payguinee.com/pay/${code}`,
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/services/payment-requests/:code
 * Get payment request by code
 */
router.get('/payment-requests/:code', optionalAuth, async (req, res, next) => {
  try {
    const { code } = req.params;

    // In production: Lookup from database
    // For now, return mock data

    res.json({
      success: true,
      data: {
        id: `REQ${Date.now()}`,
        code,
        amount: 50000,
        note: 'Remboursement',
        status: 'pending',
        requesterName: 'Mamadou Diallo',
        requesterPhone: '+224620123456',
        createdAt: new Date().toISOString(),
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/services/payment-requests/:code/pay
 * Pay a payment request
 */
router.post('/payment-requests/:code/pay', authenticate, [
  body('paymentMethod').notEmpty().withMessage('Methode de paiement requise'),
  validate,
], async (req, res, next) => {
  try {
    const { code } = req.params;
    const { paymentMethod, phone } = req.body;

    const transactionId = `PAY${Date.now()}`;

    res.json({
      success: true,
      data: {
        transactionId,
        requestCode: code,
        status: 'completed',
        message: 'Paiement effectue avec succes',
      },
    });
  } catch (error) {
    next(error);
  }
});

// ==========================================================================
// SAVINGS
// ==========================================================================

/**
 * GET /api/services/savings/goals
 * Get user's savings goals
 */
router.get('/savings/goals', authenticate, async (req, res, next) => {
  try {
    // In production: Get from database
    res.json({
      success: true,
      data: {
        goals: [],
        totalSavings: 0,
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/services/savings/goals
 * Create a savings goal
 */
router.post('/savings/goals', authenticate, [
  body('name').notEmpty().withMessage('Nom de l\'objectif requis'),
  body('targetAmount').isInt({ min: 10000 }).withMessage('Montant cible minimum 10000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { name, targetAmount, icon } = req.body;

    const goalId = `GOAL${Date.now()}`;

    res.json({
      success: true,
      data: {
        id: goalId,
        name,
        targetAmount,
        currentAmount: 0,
        icon,
        createdAt: new Date().toISOString(),
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/services/savings/goals/:id/deposit
 * Deposit to savings goal
 */
router.post('/savings/goals/:id/deposit', authenticate, [
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { id } = req.params;
    const { amount } = req.body;

    res.json({
      success: true,
      data: {
        goalId: id,
        amount,
        type: 'deposit',
        newBalance: amount,
        message: `${amount} GNF deposes avec succes`,
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/services/savings/goals/:id/withdraw
 * Withdraw from savings goal
 */
router.post('/savings/goals/:id/withdraw', authenticate, [
  body('amount').isInt({ min: 1000 }).withMessage('Montant minimum 1000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const { id } = req.params;
    const { amount } = req.body;

    res.json({
      success: true,
      data: {
        goalId: id,
        amount,
        type: 'withdraw',
        newBalance: 0,
        message: `${amount} GNF retires avec succes`,
      },
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
