/**
 * Authentication Service
 */

const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { PrismaClient } = require('@prisma/client');
const config = require('../config');
const { generateOTP, formatPhoneNumber } = require('../utils/helpers');

const prisma = new PrismaClient();

class AuthService {
  /**
   * Register a new user
   */
  async register({ phone, email, password, firstName, lastName, country = 'GN' }) {
    // Format phone number
    const formattedPhone = formatPhoneNumber(phone, country);

    // Check if user already exists
    const existingUser = await prisma.user.findFirst({
      where: {
        OR: [
          { phone: formattedPhone },
          ...(email ? [{ email: email.toLowerCase() }] : []),
        ],
      },
    });

    if (existingUser) {
      throw { statusCode: 409, message: 'Un compte existe deja avec ce numero ou email' };
    }

    // Hash password
    const passwordHash = await bcrypt.hash(password, 12);

    // Create user
    const user = await prisma.user.create({
      data: {
        phone: formattedPhone,
        email: email?.toLowerCase(),
        passwordHash,
        firstName,
        lastName,
        country,
        status: 'ACTIVE', // In production, set to PENDING and verify OTP
      },
    });

    // Create session
    const { token, session } = await this.createSession(user);

    return {
      user: this.sanitizeUser(user),
      token,
    };
  }

  /**
   * Login user
   */
  async login({ phone, password, deviceInfo, ipAddress }) {
    // Find user
    const user = await prisma.user.findFirst({
      where: {
        OR: [
          { phone: { contains: phone.replace(/\D/g, '') } },
          { email: phone.toLowerCase() },
        ],
      },
    });

    if (!user) {
      throw { statusCode: 401, message: 'Numero ou mot de passe incorrect' };
    }

    // Check password
    const isValidPassword = await bcrypt.compare(password, user.passwordHash);
    if (!isValidPassword) {
      throw { statusCode: 401, message: 'Numero ou mot de passe incorrect' };
    }

    // Check status
    if (user.status === 'BLOCKED') {
      throw { statusCode: 403, message: 'Votre compte a ete bloque' };
    }

    if (user.status === 'SUSPENDED') {
      throw { statusCode: 403, message: 'Votre compte est suspendu' };
    }

    // Create session
    const { token, session } = await this.createSession(user, deviceInfo, ipAddress);

    // Update last login
    await prisma.user.update({
      where: { id: user.id },
      data: { lastLoginAt: new Date() },
    });

    return {
      user: this.sanitizeUser(user),
      token,
    };
  }

  /**
   * Logout user
   */
  async logout(token) {
    await prisma.session.deleteMany({
      where: { token },
    });
  }

  /**
   * Refresh token
   */
  async refreshToken(oldToken) {
    const session = await prisma.session.findUnique({
      where: { token: oldToken },
      include: { user: true },
    });

    if (!session) {
      throw { statusCode: 401, message: 'Session invalide' };
    }

    // Delete old session
    await prisma.session.delete({ where: { id: session.id } });

    // Create new session
    const { token } = await this.createSession(session.user);

    return { token };
  }

  /**
   * Change password
   */
  async changePassword(userId, { currentPassword, newPassword }) {
    const user = await prisma.user.findUnique({
      where: { id: userId },
    });

    if (!user) {
      throw { statusCode: 404, message: 'Utilisateur non trouve' };
    }

    // Verify current password
    const isValidPassword = await bcrypt.compare(currentPassword, user.passwordHash);
    if (!isValidPassword) {
      throw { statusCode: 401, message: 'Mot de passe actuel incorrect' };
    }

    // Hash new password
    const passwordHash = await bcrypt.hash(newPassword, 12);

    // Update password
    await prisma.user.update({
      where: { id: userId },
      data: { passwordHash },
    });

    // Invalidate all sessions except current
    // In production, you might want to keep the current session

    return { message: 'Mot de passe modifie avec succes' };
  }

  /**
   * Verify OTP code
   */
  async verifyOtp({ phone, otp }) {
    const formattedPhone = formatPhoneNumber(phone);

    const user = await prisma.user.findFirst({
      where: { phone: { contains: phone.replace(/\D/g, '') } },
    });

    if (!user) {
      throw { statusCode: 401, message: 'Code OTP invalide' };
    }

    // In production: Verify OTP from database/cache
    // For now, accept any 6-digit code for development
    if (otp.length !== 6) {
      throw { statusCode: 401, message: 'Code OTP invalide' };
    }

    // Update user status to ACTIVE if it was PENDING
    if (user.status === 'PENDING') {
      await prisma.user.update({
        where: { id: user.id },
        data: { status: 'ACTIVE' },
      });
    }

    // Create session
    const { token } = await this.createSession(user);

    return {
      user: this.sanitizeUser(user),
      token,
    };
  }

  /**
   * Resend OTP code
   */
  async resendOtp(phone) {
    const formattedPhone = formatPhoneNumber(phone);

    const user = await prisma.user.findFirst({
      where: { phone: { contains: phone.replace(/\D/g, '') } },
    });

    if (!user) {
      // Don't reveal if user exists
      return { message: 'Si ce numero existe, un nouveau code sera envoye' };
    }

    // Generate new OTP
    const otp = generateOTP(6);

    // In production: Store OTP with expiry and send via SMS
    console.log(`OTP for ${formattedPhone}: ${otp}`);

    return { message: 'Un nouveau code a ete envoye' };
  }

  /**
   * Request password reset
   */
  async requestPasswordReset(phone) {
    const formattedPhone = formatPhoneNumber(phone);

    const user = await prisma.user.findFirst({
      where: { phone: { contains: phone.replace(/\D/g, '') } },
    });

    if (!user) {
      // Don't reveal if user exists
      return { message: 'Si ce numero existe, un code de reinitialisation sera envoye' };
    }

    // Generate OTP
    const otp = generateOTP(6);

    // In production: Store OTP with expiry and send via SMS
    // For now, just log it
    console.log(`Password reset OTP for ${formattedPhone}: ${otp}`);

    return { message: 'Si ce numero existe, un code de reinitialisation sera envoye' };
  }

  /**
   * Create a session and generate JWT token
   */
  async createSession(user, deviceInfo = null, ipAddress = null) {
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7); // 7 days

    // Generate JWT
    const token = jwt.sign(
      {
        userId: user.id,
        role: user.role,
      },
      config.jwt.secret,
      { expiresIn: config.jwt.expiresIn }
    );

    // Create session in database
    const session = await prisma.session.create({
      data: {
        userId: user.id,
        token,
        deviceInfo,
        ipAddress,
        expiresAt,
      },
    });

    return { token, session };
  }

  /**
   * Remove sensitive data from user object
   */
  sanitizeUser(user) {
    const { passwordHash, ...sanitized } = user;
    return sanitized;
  }

  /**
   * Delete user account and all associated data
   */
  async deleteAccount(userId) {
    // Log action before deletion
    await prisma.auditLog.create({
      data: {
        action: 'ACCOUNT_DELETED',
        userId,
        entity: 'User',
        entityId: userId,
        oldValue: { deletedAt: new Date().toISOString() },
      },
    });

    // Delete transactions (respect FK order)
    await prisma.transaction.deleteMany({
      where: { userId },
    });

    // Delete transfers where user is sender
    await prisma.transfer.deleteMany({
      where: { senderId: userId },
    });

    // Nullify transfers where user is recipient
    await prisma.transfer.updateMany({
      where: { recipientId: userId },
      data: { recipientId: null },
    });

    // Delete user (sessions will be auto-deleted via onDelete: Cascade)
    await prisma.user.delete({
      where: { id: userId },
    });

    return { message: 'Compte supprime avec succes' };
  }
}

module.exports = new AuthService();
