/**
 * International Transfer Service
 * Handles sending and receiving money internationally
 */

const { PrismaClient } = require('@prisma/client');
const config = require('../config');
const {
  generateReference,
  generatePickupCode,
  calculateFees,
  convertCurrency,
  formatPhoneNumber,
} = require('../utils/helpers');
const exchangeRateService = require('./exchangeRate.service');

const prisma = new PrismaClient();

class TransferService {
  /**
   * Create an outbound transfer (sending from Guinea to abroad)
   */
  async createOutboundTransfer({
    senderId,
    recipientName,
    recipientPhone,
    recipientCountry,
    amount,
    payoutMethod,
    note,
  }) {
    const sender = await prisma.user.findUnique({ where: { id: senderId } });
    if (!sender) {
      throw { statusCode: 404, message: 'Expediteur non trouve' };
    }

    // Get destination country info
    const countryInfo = config.countries[recipientCountry];
    if (!countryInfo) {
      throw { statusCode: 400, message: 'Pays de destination non supporte' };
    }

    // Get current exchange rate
    const rates = await exchangeRateService.getRates();
    const exchangeRate = exchangeRateService.getRate('GNF', countryInfo.currency, rates);

    // Calculate fees
    const corridor = `GN_${recipientCountry}`;
    const feeRate = config.feeRates[corridor] || 0.03;
    const fees = calculateFees(amount, feeRate, 5000); // Min 5000 GNF

    // Calculate amounts
    const totalCharged = amount + fees;
    const amountReceived = convertCurrency(amount, 'GNF', countryInfo.currency, rates);

    // Validate limits
    if (amount < config.limits.minTransferGNF) {
      throw { statusCode: 400, message: `Montant minimum: ${config.limits.minTransferGNF} GNF` };
    }
    if (amount > config.limits.maxTransferGNF) {
      throw { statusCode: 400, message: `Montant maximum: ${config.limits.maxTransferGNF} GNF` };
    }

    // Create transfer record
    const transfer = await prisma.transfer.create({
      data: {
        reference: generateReference('TRF'),
        type: 'SEND',
        status: 'PENDING',

        senderId,
        senderName: `${sender.firstName} ${sender.lastName}`,
        senderPhone: sender.phone,
        senderCountry: 'GN',

        recipientName,
        recipientPhone: formatPhoneNumber(recipientPhone, recipientCountry),
        recipientCountry,

        amountSent: amount,
        currencySent: 'GNF',
        amountReceived,
        currencyReceived: countryInfo.currency,
        exchangeRate,
        fees,
        totalCharged,

        payoutMethod: payoutMethod || 'MOBILE_MONEY',
        paymentMethod: 'ORANGE_MONEY', // Will be set when user pays

        pickupCode: payoutMethod === 'CASH' ? generatePickupCode() : null,
        pickupExpiresAt: payoutMethod === 'CASH' ? new Date(Date.now() + 7 * 24 * 60 * 60 * 1000) : null,

        note,
      },
    });

    return transfer;
  }

  /**
   * Create an inbound transfer (receiving in Guinea from abroad)
   * This is typically initiated by someone abroad through our partner APIs
   */
  async createInboundTransfer({
    senderName,
    senderPhone,
    senderCountry,
    recipientId,
    recipientName,
    recipientPhone,
    amount,
    currency,
    payoutMethod,
    note,
  }) {
    // Get source country info
    const countryInfo = config.countries[senderCountry];
    if (!countryInfo) {
      throw { statusCode: 400, message: 'Pays d\'origine non supporte' };
    }

    // Get current exchange rate
    const rates = await exchangeRateService.getRates();
    const exchangeRate = exchangeRateService.getRate(currency, 'GNF', rates);

    // Calculate fees
    const corridor = `${senderCountry}_GN`;
    const feeRate = config.feeRates[corridor] || 0.02;
    const fees = calculateFees(amount, feeRate);

    // Calculate amounts
    const amountAfterFees = amount - fees;
    const amountReceived = convertCurrency(amountAfterFees, currency, 'GNF', rates);

    // Create transfer record
    const transfer = await prisma.transfer.create({
      data: {
        reference: generateReference('RCV'),
        type: 'RECEIVE',
        status: 'PAID', // Already paid from abroad

        senderName,
        senderPhone: formatPhoneNumber(senderPhone, senderCountry),
        senderCountry,

        recipientId,
        recipientName,
        recipientPhone: formatPhoneNumber(recipientPhone, 'GN'),
        recipientCountry: 'GN',

        amountSent: amount,
        currencySent: currency,
        amountReceived,
        currencyReceived: 'GNF',
        exchangeRate,
        fees,
        totalCharged: amount,

        paymentMethod: 'BANK_TRANSFER', // Received via bank
        payoutMethod: payoutMethod || 'MOBILE_MONEY',

        pickupCode: generatePickupCode(),
        pickupExpiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000), // 30 days

        paidAt: new Date(),
        note,
      },
    });

    // TODO: Send SMS notification to recipient

    return transfer;
  }

  /**
   * Process payment for an outbound transfer
   */
  async processTransferPayment({ transferId, paymentMethod, phone }) {
    const transfer = await prisma.transfer.findUnique({
      where: { id: transferId },
    });

    if (!transfer) {
      throw { statusCode: 404, message: 'Transfert non trouve' };
    }

    if (transfer.status !== 'PENDING') {
      throw { statusCode: 400, message: 'Ce transfert a deja ete traite' };
    }

    // Update transfer with payment method
    await prisma.transfer.update({
      where: { id: transferId },
      data: {
        paymentMethod,
        status: 'PROCESSING',
      },
    });

    // Generate USSD code for payment
    let ussdCode;
    if (paymentMethod === 'ORANGE_MONEY') {
      // International transfer USSD code
      ussdCode = `*144*5*${transfer.reference}*${transfer.totalCharged}#`;
    } else if (paymentMethod === 'MTN_MOMO') {
      ussdCode = `*156*2*${transfer.reference}*${transfer.totalCharged}#`;
    }

    return {
      transfer,
      ussdCode,
      paymentMethod,
      totalToPay: transfer.totalCharged,
      currency: 'GNF',
    };
  }

  /**
   * Confirm payment received for a transfer
   */
  async confirmPayment(transferId, providerReference) {
    const transfer = await prisma.transfer.findUnique({
      where: { id: transferId },
    });

    if (!transfer) {
      throw { statusCode: 404, message: 'Transfert non trouve' };
    }

    await prisma.transfer.update({
      where: { id: transferId },
      data: {
        status: 'PAID',
        paymentReference: providerReference,
        paidAt: new Date(),
      },
    });

    // TODO: Initiate payout to recipient
    // This would call the payout provider API

    return { message: 'Paiement confirme' };
  }

  /**
   * Claim/receive an inbound transfer
   */
  async claimTransfer({ pickupCode, recipientPhone, payoutMethod }) {
    const transfer = await prisma.transfer.findFirst({
      where: {
        pickupCode: pickupCode.toUpperCase(),
        status: { in: ['PAID', 'READY_FOR_PICKUP'] },
      },
    });

    if (!transfer) {
      throw { statusCode: 404, message: 'Transfert non trouve ou code invalide' };
    }

    // Verify recipient phone matches
    const formattedPhone = formatPhoneNumber(recipientPhone, 'GN');
    if (!transfer.recipientPhone.includes(recipientPhone.replace(/\D/g, '').slice(-9))) {
      throw { statusCode: 400, message: 'Le numero de telephone ne correspond pas' };
    }

    // Check expiry
    if (transfer.pickupExpiresAt && new Date() > transfer.pickupExpiresAt) {
      throw { statusCode: 400, message: 'Ce code de transfert a expire' };
    }

    // Process payout
    // In production: Call mobile money API to send funds

    // Generate USSD for mobile money withdrawal
    let ussdCode;
    if (payoutMethod === 'ORANGE_MONEY') {
      ussdCode = `*144*6*${transfer.amountReceived}#`; // Simplified - actual code varies
    } else if (payoutMethod === 'MTN_MOMO') {
      ussdCode = `*156*6*${transfer.amountReceived}#`;
    }

    // Update transfer status
    await prisma.transfer.update({
      where: { id: transfer.id },
      data: {
        status: 'COMPLETED',
        payoutMethod,
        completedAt: new Date(),
      },
    });

    return {
      transfer,
      amountReceived: transfer.amountReceived,
      currency: 'GNF',
      payoutMethod,
      message: 'Transfert reclame avec succes',
    };
  }

  /**
   * Get transfer by ID
   */
  async getTransfer(transferId) {
    return prisma.transfer.findUnique({
      where: { id: transferId },
    });
  }

  /**
   * Get transfer by reference
   */
  async getTransferByReference(reference) {
    return prisma.transfer.findUnique({
      where: { reference },
    });
  }

  /**
   * Get transfer by pickup code
   */
  async getTransferByPickupCode(pickupCode) {
    return prisma.transfer.findFirst({
      where: { pickupCode: pickupCode.toUpperCase() },
    });
  }

  /**
   * Get user's transfers
   */
  async getUserTransfers(userId, { page = 1, limit = 20, type, status }) {
    const where = {
      OR: [
        { senderId: userId },
        { recipientId: userId },
      ],
    };

    if (type) where.type = type;
    if (status) where.status = status;

    const [transfers, total] = await Promise.all([
      prisma.transfer.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.transfer.count({ where }),
    ]);

    return {
      transfers,
      pagination: {
        page,
        limit,
        total,
        pages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Get transfer estimate
   */
  async getTransferEstimate({ amount, fromCountry, toCountry }) {
    const fromInfo = config.countries[fromCountry];
    const toInfo = config.countries[toCountry];

    if (!fromInfo || !toInfo) {
      throw { statusCode: 400, message: 'Pays non supporte' };
    }

    const rates = await exchangeRateService.getRates();
    const exchangeRate = exchangeRateService.getRate(fromInfo.currency, toInfo.currency, rates);

    const corridor = `${fromCountry}_${toCountry}`;
    const feeRate = config.feeRates[corridor] || 0.025;
    const fees = calculateFees(amount, feeRate, fromCountry === 'GN' ? 5000 : 1);

    const amountReceived = (amount - (fromCountry !== 'GN' ? fees : 0)) * exchangeRate;
    const totalCharged = fromCountry === 'GN' ? amount + fees : amount;

    return {
      amountSent: amount,
      currencySent: fromInfo.currency,
      fees,
      totalCharged,
      exchangeRate,
      amountReceived: Math.round(amountReceived * 100) / 100,
      currencyReceived: toInfo.currency,
      fromCountry: fromInfo,
      toCountry: toInfo,
    };
  }

  /**
   * Cancel a pending transfer
   */
  async cancelTransfer(transferId, userId) {
    const transfer = await prisma.transfer.findFirst({
      where: { id: transferId, senderId: userId },
    });

    if (!transfer) {
      throw { statusCode: 404, message: 'Transfert non trouve' };
    }

    if (transfer.status !== 'PENDING') {
      throw { statusCode: 400, message: 'Ce transfert ne peut pas etre annule' };
    }

    return prisma.transfer.update({
      where: { id: transferId },
      data: { status: 'CANCELLED' },
    });
  }
}

module.exports = new TransferService();
