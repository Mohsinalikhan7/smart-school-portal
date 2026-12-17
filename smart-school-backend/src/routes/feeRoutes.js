const express = require('express');
const router = express.Router();

const {
  createFee,
  getStudentFees,
  getStudentFeesByRollNo,
  generateMonthlyFees,
} = require('../controllers/feeController');

// Create manual fee
router.post('/', createFee);

// Generate monthly fees
router.post('/generate', generateMonthlyFees);

// Get fees by student ID
router.get('/student/:id', getStudentFees);

// Get fees by roll number
router.get('/roll/:roll_no', getStudentFeesByRollNo);

module.exports = router;