/**
 * Webhook Routes
 * Handles incoming webhooks from payment providers
 */

const express = require('express');
const paymentService = require('../services/payment.service');

const router = express.Router();

/**
 * POST /api/webhooks/flutterwave
 * Handle Flutterwave webhooks
 */
router.post('/flutterwave', async (req, res, next) => {
  try {
    const signature = req.headers['verif-hash'];

    const result = await paymentService.handleFlutterwaveWebhook(
      req.body,
      signature
    );

    res.json(result);
  } catch (error) {
    console.error('Flutterwave webhook error:', error);
    res.status(400).json({ error: 'Webhook processing failed' });
  }
});

/**
 * GET /api/webhooks/flutterwave/redirect
 * Handle Flutterwave payment redirect
 */
router.get('/flutterwave/redirect', async (req, res) => {
  const { status, tx_ref, transaction_id } = req.query;

  // In production, redirect to your frontend app
  const redirectUrl = process.env.FRONTEND_URL || 'payguinee://';

  if (status === 'successful') {
    res.redirect(`${redirectUrl}payment/success?ref=${tx_ref}`);
  } else {
    res.redirect(`${redirectUrl}payment/failed?ref=${tx_ref}`);
  }
});

/**
 * POST /api/webhooks/orange-money
 * Handle Orange Money webhooks
 */
router.post('/orange-money', async (req, res, next) => {
  try {
    console.log('Orange Money webhook received:', req.body);

    // TODO: Implement Orange Money webhook handling
    // Verify signature
    // Update transaction status

    res.json({ received: true });
  } catch (error) {
    console.error('Orange Money webhook error:', error);
    res.status(400).json({ error: 'Webhook processing failed' });
  }
});

/**
 * POST /api/webhooks/mtn-momo
 * Handle MTN MoMo webhooks
 */
router.post('/mtn-momo', async (req, res, next) => {
  try {
    console.log('MTN MoMo webhook received:', req.body);

    // TODO: Implement MTN MoMo webhook handling
    // Verify signature
    // Update transaction status

    res.json({ received: true });
  } catch (error) {
    console.error('MTN MoMo webhook error:', error);
    res.status(400).json({ error: 'Webhook processing failed' });
  }
});

module.exports = router;
