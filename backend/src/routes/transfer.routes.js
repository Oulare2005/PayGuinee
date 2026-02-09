/**
 * International Transfer Routes
 */

const express = require('express');
const { body, query, validationResult } = require('express-validator');
const { authenticate } = require('../middleware/auth');
const transferService = require('../services/transfer.service');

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
 * POST /api/transfers/estimate
 * Get transfer estimate
 */
router.post('/estimate', [
  body('amount').isFloat({ min: 1 }).withMessage('Montant requis'),
  body('fromCountry').notEmpty().withMessage('Pays d\'origine requis'),
  body('toCountry').notEmpty().withMessage('Pays de destination requis'),
  validate,
], async (req, res, next) => {
  try {
    const estimate = await transferService.getTransferEstimate({
      amount: req.body.amount,
      fromCountry: req.body.fromCountry,
      toCountry: req.body.toCountry,
    });

    res.json({
      success: true,
      data: { estimate },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transfers/send
 * Create an outbound transfer (send money from Guinea)
 */
router.post('/send', authenticate, [
  body('recipientName').notEmpty().withMessage('Nom du destinataire requis'),
  body('recipientPhone').notEmpty().withMessage('Telephone du destinataire requis'),
  body('recipientCountry').notEmpty().withMessage('Pays du destinataire requis'),
  body('amount').isInt({ min: 10000 }).withMessage('Montant minimum 10,000 GNF'),
  validate,
], async (req, res, next) => {
  try {
    const transfer = await transferService.createOutboundTransfer({
      senderId: req.user.id,
      recipientName: req.body.recipientName,
      recipientPhone: req.body.recipientPhone,
      recipientCountry: req.body.recipientCountry,
      amount: req.body.amount,
      payoutMethod: req.body.payoutMethod,
      note: req.body.note,
    });

    res.status(201).json({
      success: true,
      data: { transfer },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transfers/:id/pay
 * Pay for a transfer
 */
router.post('/:id/pay', authenticate, [
  body('paymentMethod').notEmpty().withMessage('Mode de paiement requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await transferService.processTransferPayment({
      transferId: req.params.id,
      paymentMethod: req.body.paymentMethod,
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
 * POST /api/transfers/receive
 * Claim an inbound transfer (receive money in Guinea)
 */
router.post('/receive', [
  body('pickupCode').notEmpty().withMessage('Code de retrait requis'),
  body('recipientPhone').notEmpty().withMessage('Numero de telephone requis'),
  body('payoutMethod').notEmpty().withMessage('Mode de reception requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await transferService.claimTransfer({
      pickupCode: req.body.pickupCode,
      recipientPhone: req.body.recipientPhone,
      payoutMethod: req.body.payoutMethod,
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
 * GET /api/transfers/lookup/:code
 * Lookup transfer by pickup code
 */
router.get('/lookup/:code', async (req, res, next) => {
  try {
    const transfer = await transferService.getTransferByPickupCode(req.params.code);

    if (!transfer) {
      return res.status(404).json({
        success: false,
        error: { message: 'Transfert non trouve' },
      });
    }

    // Return limited info for security
    res.json({
      success: true,
      data: {
        transfer: {
          id: transfer.id,
          senderName: transfer.senderName,
          senderCountry: transfer.senderCountry,
          amountReceived: transfer.amountReceived,
          currencyReceived: transfer.currencyReceived,
          status: transfer.status,
          createdAt: transfer.createdAt,
        },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/transfers/:id
 * Get transfer by ID
 */
router.get('/:id', authenticate, async (req, res, next) => {
  try {
    const transfer = await transferService.getTransfer(req.params.id);

    if (!transfer) {
      return res.status(404).json({
        success: false,
        error: { message: 'Transfert non trouve' },
      });
    }

    // Check ownership
    if (transfer.senderId !== req.user.id &&
        transfer.recipientId !== req.user.id &&
        req.user.role !== 'ADMIN') {
      return res.status(403).json({
        success: false,
        error: { message: 'Acces non autorise' },
      });
    }

    res.json({
      success: true,
      data: { transfer },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/transfers
 * Get user's transfers
 */
router.get('/', authenticate, [
  query('page').optional().isInt({ min: 1 }),
  query('limit').optional().isInt({ min: 1, max: 100 }),
  validate,
], async (req, res, next) => {
  try {
    const result = await transferService.getUserTransfers(req.user.id, {
      page: parseInt(req.query.page) || 1,
      limit: parseInt(req.query.limit) || 20,
      type: req.query.type,
      status: req.query.status,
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
 * POST /api/transfers/:id/cancel
 * Cancel a pending transfer
 */
router.post('/:id/cancel', authenticate, async (req, res, next) => {
  try {
    const transfer = await transferService.cancelTransfer(
      req.params.id,
      req.user.id
    );

    res.json({
      success: true,
      data: { transfer },
      message: 'Transfert annule',
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
