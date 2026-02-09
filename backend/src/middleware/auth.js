/**
 * Authentication Middleware
 */

const jwt = require('jsonwebtoken');
const { PrismaClient } = require('@prisma/client');
const config = require('../config');

const prisma = new PrismaClient();

/**
 * Verify JWT token and attach user to request
 */
const authenticate = async (req, res, next) => {
  try {
    // Get token from header
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        error: { message: 'Token d\'authentification requis' },
      });
    }

    const token = authHeader.split(' ')[1];

    // Verify token
    const decoded = jwt.verify(token, config.jwt.secret);

    // Check if session exists and is valid
    const session = await prisma.session.findUnique({
      where: { token },
      include: { user: true },
    });

    if (!session) {
      return res.status(401).json({
        success: false,
        error: { message: 'Session invalide ou expiree' },
      });
    }

    if (new Date() > session.expiresAt) {
      // Delete expired session
      await prisma.session.delete({ where: { id: session.id } });
      return res.status(401).json({
        success: false,
        error: { message: 'Session expiree' },
      });
    }

    // Check user status
    if (session.user.status !== 'ACTIVE') {
      return res.status(403).json({
        success: false,
        error: { message: 'Compte non actif' },
      });
    }

    // Attach user to request
    req.user = session.user;
    req.session = session;

    next();
  } catch (error) {
    if (error.name === 'JsonWebTokenError' || error.name === 'TokenExpiredError') {
      return res.status(401).json({
        success: false,
        error: { message: 'Token invalide' },
      });
    }
    next(error);
  }
};

/**
 * Optional authentication - doesn't fail if no token
 */
const optionalAuth = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return next();
    }

    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, config.jwt.secret);

    const session = await prisma.session.findUnique({
      where: { token },
      include: { user: true },
    });

    if (session && new Date() <= session.expiresAt) {
      req.user = session.user;
      req.session = session;
    }

    next();
  } catch (error) {
    // Ignore auth errors for optional auth
    next();
  }
};

/**
 * Require specific roles
 */
const requireRole = (...roles) => {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        error: { message: 'Authentification requise' },
      });
    }

    if (!roles.includes(req.user.role)) {
      return res.status(403).json({
        success: false,
        error: { message: 'Acces non autorise' },
      });
    }

    next();
  };
};

/**
 * Require merchant role
 */
const requireMerchant = (req, res, next) => {
  if (!req.user) {
    return res.status(401).json({
      success: false,
      error: { message: 'Authentification requise' },
    });
  }

  if (!req.user.isMerchant && req.user.role !== 'ADMIN' && req.user.role !== 'SUPER_ADMIN') {
    return res.status(403).json({
      success: false,
      error: { message: 'Compte marchand requis' },
    });
  }

  next();
};

/**
 * Require admin role
 */
const requireAdmin = requireRole('ADMIN', 'SUPER_ADMIN');

module.exports = {
  authenticate,
  optionalAuth,
  requireRole,
  requireMerchant,
  requireAdmin,
};
