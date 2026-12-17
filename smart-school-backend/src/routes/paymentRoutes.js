const express = require('express');
const router = express.Router();

const {
  requestPayment,
  approvePayment,
  getPendingPayments,
} = require('../controllers/paymentController');

router.post('/request', requestPayment);
router.post('/approve', approvePayment);
router.get('/pending', getPendingPayments);

module.exports = router;