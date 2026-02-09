/**
 * Admin Routes
 */

const express = require('express');
const { body, query, validationResult } = require('express-validator');
const { PrismaClient } = require('@prisma/client');
const { authenticate, requireAdmin } = require('../middleware/auth');

const router = express.Router();
const prisma = new PrismaClient();

// All admin routes require authentication and admin role
router.use(authenticate, requireAdmin);

/**
 * GET /api/admin/dashboard
 * Get dashboard statistics
 */
router.get('/dashboard', async (req, res, next) => {
  try {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const thisMonth = new Date(today.getFullYear(), today.getMonth(), 1);

    const [
      totalUsers,
      totalMerchants,
      todayTransactions,
      monthTransactions,
      totalTransactions,
      pendingTransfers,
    ] = await Promise.all([
      prisma.user.count(),
      prisma.user.count({ where: { isMerchant: true } }),
      prisma.transaction.aggregate({
        where: { status: 'COMPLETED', createdAt: { gte: today } },
        _sum: { amount: true },
        _count: { id: true },
      }),
      prisma.transaction.aggregate({
        where: { status: 'COMPLETED', createdAt: { gte: thisMonth } },
        _sum: { amount: true },
        _count: { id: true },
      }),
      prisma.transaction.aggregate({
        where: { status: 'COMPLETED' },
        _sum: { amount: true },
        _count: { id: true },
      }),
      prisma.transfer.count({ where: { status: 'PENDING' } }),
    ]);

    res.json({
      success: true,
      data: {
        users: {
          total: totalUsers,
          merchants: totalMerchants,
        },
        transactions: {
          today: {
            count: todayTransactions._count.id || 0,
            amount: todayTransactions._sum.amount || 0,
          },
          thisMonth: {
            count: monthTransactions._count.id || 0,
            amount: monthTransactions._sum.amount || 0,
          },
          total: {
            count: totalTransactions._count.id || 0,
            amount: totalTransactions._sum.amount || 0,
          },
        },
        transfers: {
          pending: pendingTransfers,
        },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/admin/users
 * List all users
 */
router.get('/users', async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const search = req.query.search;
    const role = req.query.role;
    const status = req.query.status;

    const where = {};
    if (search) {
      where.OR = [
        { phone: { contains: search } },
        { email: { contains: search } },
        { firstName: { contains: search } },
        { lastName: { contains: search } },
      ];
    }
    if (role) where.role = role;
    if (status) where.status = status;

    const [users, total] = await Promise.all([
      prisma.user.findMany({
        where,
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
          createdAt: true,
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.user.count({ where }),
    ]);

    res.json({
      success: true,
      data: {
        users,
        pagination: { page, limit, total, pages: Math.ceil(total / limit) },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/admin/users/:id/status
 * Update user status
 */
router.put('/users/:id/status', async (req, res, next) => {
  try {
    const { status } = req.body;

    if (!['ACTIVE', 'SUSPENDED', 'BLOCKED'].includes(status)) {
      return res.status(400).json({
        success: false,
        error: { message: 'Statut invalide' },
      });
    }

    await prisma.user.update({
      where: { id: req.params.id },
      data: { status },
    });

    res.json({
      success: true,
      message: 'Statut mis a jour',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/admin/transactions
 * List all transactions
 */
router.get('/transactions', async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const status = req.query.status;
    const type = req.query.type;

    const where = {};
    if (status) where.status = status;
    if (type) where.type = type;

    const [transactions, total] = await Promise.all([
      prisma.transaction.findMany({
        where,
        include: {
          user: {
            select: { firstName: true, lastName: true, phone: true },
          },
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.transaction.count({ where }),
    ]);

    res.json({
      success: true,
      data: {
        transactions,
        pagination: { page, limit, total, pages: Math.ceil(total / limit) },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/admin/transfers
 * List all transfers
 */
router.get('/transfers', async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const status = req.query.status;
    const type = req.query.type;

    const where = {};
    if (status) where.status = status;
    if (type) where.type = type;

    const [transfers, total] = await Promise.all([
      prisma.transfer.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.transfer.count({ where }),
    ]);

    res.json({
      success: true,
      data: {
        transfers,
        pagination: { page, limit, total, pages: Math.ceil(total / limit) },
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/admin/transfers/:id/status
 * Update transfer status
 */
router.put('/transfers/:id/status', async (req, res, next) => {
  try {
    const { status, adminNote } = req.body;

    await prisma.transfer.update({
      where: { id: req.params.id },
      data: {
        status,
        ...(adminNote && { adminNote }),
        ...(status === 'COMPLETED' && { completedAt: new Date() }),
      },
    });

    res.json({
      success: true,
      message: 'Transfert mis a jour',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/admin/settings
 * Get system settings
 */
router.get('/settings', async (req, res, next) => {
  try {
    const settings = await prisma.setting.findMany();

    const settingsMap = {};
    settings.forEach(s => {
      settingsMap[s.key] = s.value;
    });

    res.json({
      success: true,
      data: { settings: settingsMap },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * PUT /api/admin/settings
 * Update system settings
 */
router.put('/settings', async (req, res, next) => {
  try {
    const updates = Object.entries(req.body).map(([key, value]) => {
      return prisma.setting.upsert({
        where: { key },
        update: { value: String(value) },
        create: { key, value: String(value) },
      });
    });

    await prisma.$transaction(updates);

    res.json({
      success: true,
      message: 'Parametres mis a jour',
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
