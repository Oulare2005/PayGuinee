/**
 * Merchant Routes
 */

const express = require('express');
const { body, query, validationResult } = require('express-validator');
const { PrismaClient } = require('@prisma/client');
const { authenticate, requireMerchant } = require('../middleware/auth');

const router = express.Router();
const prisma = new PrismaClient();

/**
 * GET /api/merchants/:code
 * Get merchant info by code (public)
 */
router.get('/:code', async (req, res, next) => {
  try {
    const merchant = await prisma.user.findFirst({
      where: {
        merchantCode: req.params.code.toUpperCase(),
        isMerchant: true,
        status: 'ACTIVE',
      },
      select: {
        merchantCode: true,
        businessName: true,
        firstName: true,
        lastName: true,
        city: true,
      },
    });

    if (!merchant) {
      return res.status(404).json({
        success: false,
        error: { message: 'Marchand non trouve' },
      });
    }

    res.json({
      success: true,
      data: {
        merchant: {
          code: merchant.merchantCode,
          name: merchant.businessName || `${merchant.firstName} ${merchant.lastName}`,
          city: merchant.city,
        },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/merchants/me/stats
 * Get merchant statistics
 */
router.get('/me/stats', authenticate, requireMerchant, async (req, res, next) => {
  try {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const thisMonth = new Date(today.getFullYear(), today.getMonth(), 1);

    // Get transaction stats
    const [todayStats, monthStats, totalStats] = await Promise.all([
      // Today
      prisma.transaction.aggregate({
        where: {
          merchantCode: req.user.merchantCode,
          status: 'COMPLETED',
          createdAt: { gte: today },
        },
        _sum: { amount: true },
        _count: { id: true },
      }),
      // This month
      prisma.transaction.aggregate({
        where: {
          merchantCode: req.user.merchantCode,
          status: 'COMPLETED',
          createdAt: { gte: thisMonth },
        },
        _sum: { amount: true },
        _count: { id: true },
      }),
      // All time
      prisma.transaction.aggregate({
        where: {
          merchantCode: req.user.merchantCode,
          status: 'COMPLETED',
        },
        _sum: { amount: true },
        _count: { id: true },
      }),
    ]);

    res.json({
      success: true,
      data: {
        today: {
          amount: todayStats._sum.amount || 0,
          count: todayStats._count.id || 0,
        },
        thisMonth: {
          amount: monthStats._sum.amount || 0,
          count: monthStats._count.id || 0,
        },
        total: {
          amount: totalStats._sum.amount || 0,
          count: totalStats._count.id || 0,
        },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/merchants/me/transactions
 * Get merchant's received payments
 */
router.get('/me/transactions', authenticate, requireMerchant, async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;

    const [transactions, total] = await Promise.all([
      prisma.transaction.findMany({
        where: { merchantCode: req.user.merchantCode },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.transaction.count({
        where: { merchantCode: req.user.merchantCode },
      }),
    ]);

    res.json({
      success: true,
      data: {
        transactions,
        pagination: {
          page,
          limit,
          total,
          pages: Math.ceil(total / limit),
        },
      },
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
