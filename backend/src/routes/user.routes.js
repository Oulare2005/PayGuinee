/**
 * User Routes
 */

const express = require('express');
const { body, validationResult } = require('express-validator');
const { PrismaClient } = require('@prisma/client');
const { authenticate } = require('../middleware/auth');
const { generateMerchantCode } = require('../utils/helpers');

const router = express.Router();
const prisma = new PrismaClient();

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
 * GET /api/users/profile
 * Get current user profile
 */
router.get('/profile', authenticate, async (req, res) => {
  const user = await prisma.user.findUnique({
    where: { id: req.user.id },
    select: {
      id: true,
      phone: true,
      email: true,
      firstName: true,
      lastName: true,
      role: true,
      status: true,
      isMerchant: true,
      merchantCode: true,
      businessName: true,
      orangeMoneyNumber: true,
      mtnMomoNumber: true,
      country: true,
      createdAt: true,
    },
  });

  res.json({
    success: true,
    data: { user },
  });
});

/**
 * PUT /api/users/profile
 * Update user profile
 */
router.put('/profile', authenticate, [
  body('firstName').optional().notEmpty(),
  body('lastName').optional().notEmpty(),
  body('email').optional().isEmail(),
  validate,
], async (req, res, next) => {
  try {
    const { firstName, lastName, email, address, city } = req.body;

    const user = await prisma.user.update({
      where: { id: req.user.id },
      data: {
        ...(firstName && { firstName }),
        ...(lastName && { lastName }),
        ...(email && { email: email.toLowerCase() }),
        ...(address && { address }),
        ...(city && { city }),
      },
      select: {
        id: true,
        phone: true,
        email: true,
        firstName: true,
        lastName: true,
        address: true,
        city: true,
      },
    });

    res.json({
      success: true,
      data: { user },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/users/mobile-money
 * Update mobile money numbers
 */
router.put('/mobile-money', authenticate, [
  body('orangeMoneyNumber').optional(),
  body('mtnMomoNumber').optional(),
  validate,
], async (req, res, next) => {
  try {
    const { orangeMoneyNumber, mtnMomoNumber } = req.body;

    const user = await prisma.user.update({
      where: { id: req.user.id },
      data: {
        ...(orangeMoneyNumber !== undefined && { orangeMoneyNumber }),
        ...(mtnMomoNumber !== undefined && { mtnMomoNumber }),
      },
    });

    res.json({
      success: true,
      message: 'Numeros mobile money mis a jour',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/users/bank-account
 * Update bank account for international transfers
 */
router.put('/bank-account', authenticate, [
  body('bankName').optional(),
  body('bankAccountNumber').optional(),
  body('bankIban').optional(),
  body('bankSwift').optional(),
  validate,
], async (req, res, next) => {
  try {
    const { bankName, bankAccountNumber, bankIban, bankSwift } = req.body;

    await prisma.user.update({
      where: { id: req.user.id },
      data: {
        ...(bankName !== undefined && { bankName }),
        ...(bankAccountNumber !== undefined && { bankAccountNumber }),
        ...(bankIban !== undefined && { bankIban }),
        ...(bankSwift !== undefined && { bankSwift }),
      },
    });

    res.json({
      success: true,
      message: 'Compte bancaire mis a jour',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/users/become-merchant
 * Register as a merchant
 */
router.post('/become-merchant', authenticate, [
  body('businessName').notEmpty().withMessage('Nom du commerce requis'),
  body('orangeMoneyNumber').optional(),
  body('mtnMomoNumber').optional(),
  validate,
], async (req, res, next) => {
  try {
    const { businessName, orangeMoneyNumber, mtnMomoNumber } = req.body;

    // Check if already a merchant
    if (req.user.isMerchant) {
      return res.status(400).json({
        success: false,
        error: { message: 'Vous etes deja enregistre comme marchand' },
      });
    }

    // Generate merchant code
    const merchantCode = generateMerchantCode();

    const user = await prisma.user.update({
      where: { id: req.user.id },
      data: {
        isMerchant: true,
        merchantCode,
        businessName,
        role: 'MERCHANT',
        ...(orangeMoneyNumber && { orangeMoneyNumber }),
        ...(mtnMomoNumber && { mtnMomoNumber }),
      },
    });

    res.json({
      success: true,
      data: {
        merchantCode: user.merchantCode,
        businessName: user.businessName,
      },
      message: 'Compte marchand cree avec succes',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/users/merchant
 * Update merchant information
 */
router.put('/merchant', authenticate, async (req, res, next) => {
  try {
    if (!req.user.isMerchant) {
      return res.status(403).json({
        success: false,
        error: { message: 'Vous n\'etes pas un marchand' },
      });
    }

    const { businessName } = req.body;

    await prisma.user.update({
      where: { id: req.user.id },
      data: {
        ...(businessName && { businessName }),
      },
    });

    res.json({
      success: true,
      message: 'Informations marchand mises a jour',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/users/sessions
 * Get user's active sessions
 */
router.get('/sessions', authenticate, async (req, res) => {
  const sessions = await prisma.session.findMany({
    where: {
      userId: req.user.id,
      expiresAt: { gt: new Date() },
    },
    select: {
      id: true,
      deviceInfo: true,
      ipAddress: true,
      createdAt: true,
      expiresAt: true,
    },
    orderBy: { createdAt: 'desc' },
  });

  res.json({
    success: true,
    data: { sessions },
  });
});

/**
 * DELETE /api/users/sessions/:sessionId
 * Revoke a session
 */
router.delete('/sessions/:sessionId', authenticate, async (req, res, next) => {
  try {
    await prisma.session.deleteMany({
      where: {
        id: req.params.sessionId,
        userId: req.user.id,
      },
    });

    res.json({
      success: true,
      message: 'Session revoquee',
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
