/**
 * Authentication Routes
 */

const express = require('express');
const { body, validationResult } = require('express-validator');
const authService = require('../services/auth.service');
const { authenticate } = require('../middleware/auth');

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
 * POST /api/auth/register
 * Register a new user
 */
router.post('/register', [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  body('password').isLength({ min: 6 }).withMessage('Mot de passe minimum 6 caracteres'),
  body('firstName').notEmpty().withMessage('Prenom requis'),
  body('lastName').notEmpty().withMessage('Nom requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.register(req.body);
    res.status(201).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/login
 * Login user
 */
router.post('/login', [
  body('phone').notEmpty().withMessage('Numero ou email requis'),
  body('password').notEmpty().withMessage('Mot de passe requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.login({
      ...req.body,
      deviceInfo: req.headers['user-agent'],
      ipAddress: req.ip,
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
 * POST /api/auth/logout
 * Logout user
 */
router.post('/logout', authenticate, async (req, res, next) => {
  try {
    const token = req.headers.authorization?.split(' ')[1];
    await authService.logout(token);
    res.json({
      success: true,
      message: 'Deconnexion reussie',
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/refresh
 * Refresh access token
 */
router.post('/refresh', async (req, res, next) => {
  try {
    const token = req.headers.authorization?.split(' ')[1];
    const result = await authService.refreshToken(token);
    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/change-password
 * Change user password
 */
router.post('/change-password', authenticate, [
  body('currentPassword').notEmpty().withMessage('Mot de passe actuel requis'),
  body('newPassword').isLength({ min: 6 }).withMessage('Nouveau mot de passe minimum 6 caracteres'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.changePassword(req.user.id, req.body);
    res.json({
      success: true,
      message: result.message,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/verify-otp
 * Verify OTP code
 */
router.post('/verify-otp', [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  body('otp').notEmpty().isLength({ min: 6, max: 6 }).withMessage('Code OTP invalide'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.verifyOtp(req.body);
    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/resend-otp
 * Resend OTP code
 */
router.post('/resend-otp', [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.resendOtp(req.body.phone);
    res.json({
      success: true,
      message: result.message,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/auth/forgot-password
 * Request password reset
 */
router.post('/forgot-password', [
  body('phone').notEmpty().withMessage('Numero de telephone requis'),
  validate,
], async (req, res, next) => {
  try {
    const result = await authService.requestPasswordReset(req.body.phone);
    res.json({
      success: true,
      message: result.message,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/auth/me
 * Get current user
 */
router.get('/me', authenticate, async (req, res) => {
  res.json({
    success: true,
    data: { user: req.user },
  });
});

/**
 * DELETE /api/auth/delete-account
 * Delete user account
 */
router.delete('/delete-account', authenticate, async (req, res, next) => {
  try {
    const result = await authService.deleteAccount(req.user.id);
    res.json({
      success: true,
      message: result.message,
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
