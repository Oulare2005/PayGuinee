/**
 * Payment Service
 * Handles all payment processing including mobile money and card payments
 */

const axios = require('axios');
const { PrismaClient } = require('@prisma/client');
const config = require('../config');
const { generateReference, calculateFees, getMobileProvider } = require('../utils/helpers');

const prisma = new PrismaClient();

class PaymentService {
  constructor() {
    // Flutterwave API client
    this.flutterwaveApi = axios.create({
      baseURL: 'https://api.flutterwave.com/v3',
      headers: {
        'Authorization': `Bearer ${config.flutterwave.secretKey}`,
        'Content-Type': 'application/json',
      },
    });
  }

  /**
   * Create a QR payment transaction
   */
  async createQrPayment({ userId, amount, merchantCode, description }) {
    // Find merchant
    const merchant = await prisma.user.findFirst({
      where: { merchantCode, isMerchant: true },
    });

    if (!merchant) {
      throw { statusCode: 404, message: 'Marchand non trouve' };
    }

    // Calculate fees
    const feeRate = config.feeRates.QR_PAYMENT;
    const fees = calculateFees(amount, feeRate, 100); // Min 100 GNF
    const totalAmount = amount + fees;

    // Create transaction record
    const transaction = await prisma.transaction.create({
      data: {
        reference: generateReference('QR'),
        type: 'QR_PAYMENT',
        status: 'PENDING',
        userId,
        amount,
        currency: 'GNF',
        fees,
        totalAmount,
        paymentMethod: 'ORANGE_MONEY', // Will be updated when user pays
        merchantCode,
        merchantName: merchant.businessName || `${merchant.firstName} ${merchant.lastName}`,
        description,
      },
    });

    return transaction;
  }

  /**
   * Process mobile money payment (Orange Money / MTN MoMo)
   */
  async processMobileMoneyPayment({ transactionId, phone, provider }) {
    const transaction = await prisma.transaction.findUnique({
      where: { id: transactionId },
    });

    if (!transaction) {
      throw { statusCode: 404, message: 'Transaction non trouvee' };
    }

    if (transaction.status !== 'PENDING') {
      throw { statusCode: 400, message: 'Transaction deja traitee' };
    }

    // Detect provider from phone if not specified
    const paymentProvider = provider || getMobileProvider(phone);
    if (!paymentProvider) {
      throw { statusCode: 400, message: 'Numero de telephone invalide' };
    }

    // Update transaction with payment method
    await prisma.transaction.update({
      where: { id: transactionId },
      data: {
        paymentMethod: paymentProvider,
        status: 'PROCESSING',
      },
    });

    // In production: Call actual mobile money API
    // For now, generate USSD code for manual payment
    let ussdCode;
    if (paymentProvider === 'ORANGE_MONEY') {
      ussdCode = `*144*4*1*${transaction.merchantCode}*${transaction.totalAmount}#`;
    } else if (paymentProvider === 'MTN_MOMO') {
      ussdCode = `*156*1*${transaction.merchantCode}*${transaction.totalAmount}#`;
    }

    return {
      transaction,
      ussdCode,
      provider: paymentProvider,
      instructions: paymentProvider === 'ORANGE_MONEY'
        ? 'Composez le code USSD et entrez votre code PIN Orange Money'
        : 'Composez le code USSD et entrez votre code PIN MTN MoMo',
    };
  }

  /**
   * Process card payment via Flutterwave
   */
  async processCardPayment({ transactionId, cardDetails, email }) {
    const transaction = await prisma.transaction.findUnique({
      where: { id: transactionId },
      include: { user: true },
    });

    if (!transaction) {
      throw { statusCode: 404, message: 'Transaction non trouvee' };
    }

    try {
      // Create Flutterwave charge
      const response = await this.flutterwaveApi.post('/charges?type=card', {
        card_number: cardDetails.number,
        cvv: cardDetails.cvv,
        expiry_month: cardDetails.expiryMonth,
        expiry_year: cardDetails.expiryYear,
        currency: 'GNF',
        amount: transaction.totalAmount,
        email: email || transaction.user.email,
        tx_ref: transaction.reference,
        redirect_url: `${config.apiUrl}/api/webhooks/flutterwave/redirect`,
        meta: {
          transactionId: transaction.id,
        },
      });

      // Update transaction
      await prisma.transaction.update({
        where: { id: transactionId },
        data: {
          paymentMethod: 'CARD',
          provider: 'flutterwave',
          providerReference: response.data.data.flw_ref,
          status: 'PROCESSING',
        },
      });

      return {
        status: response.data.status,
        message: response.data.message,
        data: response.data.data,
      };
    } catch (error) {
      // Update transaction as failed
      await prisma.transaction.update({
        where: { id: transactionId },
        data: {
          status: 'FAILED',
          errorCode: error.response?.data?.code || 'PAYMENT_ERROR',
          errorMessage: error.response?.data?.message || 'Echec du paiement',
        },
      });

      throw { statusCode: 400, message: 'Echec du paiement par carte' };
    }
  }

  /**
   * Initialize Flutterwave payment (redirect method)
   */
  async initializeFlutterwavePayment({ transactionId, paymentMethod, email, phone }) {
    const transaction = await prisma.transaction.findUnique({
      where: { id: transactionId },
      include: { user: true },
    });

    if (!transaction) {
      throw { statusCode: 404, message: 'Transaction non trouvee' };
    }

    try {
      const payload = {
        tx_ref: transaction.reference,
        amount: Number(transaction.totalAmount),
        currency: 'GNF',
        redirect_url: `${config.apiUrl}/api/webhooks/flutterwave/redirect`,
        payment_options: paymentMethod || 'card,mobilemoney',
        customer: {
          email: email || transaction.user.email || `${transaction.user.phone}@payguinee.com`,
          phone_number: phone || transaction.user.phone,
          name: `${transaction.user.firstName} ${transaction.user.lastName}`,
        },
        customizations: {
          title: 'PayGuinee',
          description: transaction.description || 'Paiement PayGuinee',
          logo: 'https://payguinee.com/logo.png',
        },
        meta: {
          transactionId: transaction.id,
          userId: transaction.userId,
        },
      };

      const response = await this.flutterwaveApi.post('/payments', payload);

      // Update transaction
      await prisma.transaction.update({
        where: { id: transactionId },
        data: {
          provider: 'flutterwave',
          status: 'PROCESSING',
        },
      });

      return {
        status: 'success',
        paymentLink: response.data.data.link,
      };
    } catch (error) {
      console.error('Flutterwave error:', error.response?.data || error.message);
      throw { statusCode: 400, message: 'Erreur lors de l\'initialisation du paiement' };
    }
  }

  /**
   * Verify Flutterwave payment
   */
  async verifyFlutterwavePayment(transactionId) {
    const transaction = await prisma.transaction.findUnique({
      where: { id: transactionId },
    });

    if (!transaction) {
      throw { statusCode: 404, message: 'Transaction non trouvee' };
    }

    try {
      const response = await this.flutterwaveApi.get(
        `/transactions/verify_by_reference?tx_ref=${transaction.reference}`
      );

      const paymentData = response.data.data;

      if (paymentData.status === 'successful') {
        // Update transaction as completed
        await prisma.transaction.update({
          where: { id: transactionId },
          data: {
            status: 'COMPLETED',
            providerReference: paymentData.flw_ref,
            completedAt: new Date(),
          },
        });

        return { status: 'completed', transaction };
      } else {
        // Update transaction as failed
        await prisma.transaction.update({
          where: { id: transactionId },
          data: {
            status: 'FAILED',
            errorMessage: paymentData.status,
          },
        });

        return { status: 'failed', transaction };
      }
    } catch (error) {
      throw { statusCode: 400, message: 'Erreur lors de la verification' };
    }
  }

  /**
   * Handle Flutterwave webhook
   */
  async handleFlutterwaveWebhook(payload, signature) {
    // Verify webhook signature
    // const hash = crypto.createHmac('sha256', config.flutterwave.webhookSecret)
    //   .update(JSON.stringify(payload))
    //   .digest('hex');
    // if (hash !== signature) {
    //   throw { statusCode: 401, message: 'Invalid webhook signature' };
    // }

    const { event, data } = payload;

    if (event === 'charge.completed') {
      const transaction = await prisma.transaction.findUnique({
        where: { reference: data.tx_ref },
      });

      if (transaction && transaction.status !== 'COMPLETED') {
        await prisma.transaction.update({
          where: { id: transaction.id },
          data: {
            status: data.status === 'successful' ? 'COMPLETED' : 'FAILED',
            providerReference: data.flw_ref,
            completedAt: data.status === 'successful' ? new Date() : null,
          },
        });
      }
    }

    return { received: true };
  }

  /**
   * Get transaction by ID
   */
  async getTransaction(transactionId) {
    return prisma.transaction.findUnique({
      where: { id: transactionId },
    });
  }

  /**
   * Get transaction by reference
   */
  async getTransactionByReference(reference) {
    return prisma.transaction.findUnique({
      where: { reference },
    });
  }

  /**
   * Get user transactions
   */
  async getUserTransactions(userId, { page = 1, limit = 20, status, type }) {
    const where = { userId };

    if (status) where.status = status;
    if (type) where.type = type;

    const [transactions, total] = await Promise.all([
      prisma.transaction.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.transaction.count({ where }),
    ]);

    return {
      transactions,
      pagination: {
        page,
        limit,
        total,
        pages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Cancel a pending transaction
   */
  async cancelTransaction(transactionId, userId) {
    const transaction = await prisma.transaction.findFirst({
      where: { id: transactionId, userId },
    });

    if (!transaction) {
      throw { statusCode: 404, message: 'Transaction non trouvee' };
    }

    if (transaction.status !== 'PENDING') {
      throw { statusCode: 400, message: 'Cette transaction ne peut pas etre annulee' };
    }

    return prisma.transaction.update({
      where: { id: transactionId },
      data: { status: 'CANCELLED' },
    });
  }
}

module.exports = new PaymentService();
