const pool = require('../config/db');

// 🧑‍🎓 Student sends payment request
const requestPayment = async (req, res) => {
  try {
    const { fee_id, amount_paid } = req.body;

    if (!fee_id || !amount_paid) {
      return res.status(400).json({
        message: 'fee_id and amount_paid are required',
      });
    }

    const paymentAmount = Number(amount_paid);

    if (paymentAmount <= 0) {
      return res.status(400).json({
        message: 'Payment amount must be greater than 0',
      });
    }

    const feeResult = await pool.query(
      `
      SELECT *
      FROM fees
      WHERE id = $1
      `,
      [fee_id]
    );

    if (feeResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Fee record not found',
      });
    }

    const fee = feeResult.rows[0];

    const totalFee = Number(fee.total_fee);
    const paidAmount = Number(fee.paid_amount);
    const remainingFee = totalFee - paidAmount;

    if (paymentAmount > remainingFee) {
      return res.status(400).json({
        message: `Payment amount cannot exceed remaining fee. Remaining fee is Rs. ${remainingFee}`,
      });
    }

    const pendingResult = await pool.query(
      `
      SELECT COALESCE(SUM(amount_paid), 0) AS pending_amount
      FROM payments
      WHERE fee_id = $1
      AND status = 'pending'
      `,
      [fee_id]
    );

    const pendingAmount = Number(pendingResult.rows[0].pending_amount);
    const availableToRequest = remainingFee - pendingAmount;

    if (paymentAmount > availableToRequest) {
      return res.status(400).json({
        message: `You already have pending payment requests. Available amount to request is Rs. ${availableToRequest}`,
      });
    }

    const result = await pool.query(
      `
      INSERT INTO payments (fee_id, amount_paid, status)
      VALUES ($1, $2, 'pending')
      RETURNING *;
      `,
      [fee_id, paymentAmount]
    );

    res.status(201).json({
      message: 'Payment request sent',
      payment: result.rows[0],
    });
  } catch (error) {
    console.error(error.message);

    res.status(500).json({
      message: 'Error sending payment request',
      error: error.message,
    });
  }
};

// 👨‍💼 Admin approves payment
const approvePayment = async (req, res) => {
  try {
    const { payment_id } = req.body;

    // Find payment
    const paymentResult = await pool.query(
      `SELECT * FROM payments WHERE id = $1`,
      [payment_id]
    );

    if (paymentResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Payment not found',
      });
    }

    const payment = paymentResult.rows[0];

    // Already approved check
    if (payment.status === 'approved') {
      return res.status(400).json({
        message: 'Payment already approved',
      });
    }

    // Find fee record
    const feeResult = await pool.query(
      `SELECT * FROM fees WHERE id = $1`,
      [payment.fee_id]
    );

    if (feeResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Fee record not found',
      });
    }

    const fee = feeResult.rows[0];

    const currentPaid = Number(fee.paid_amount);
    const totalFee = Number(fee.total_fee);
    const paymentAmount = Number(payment.amount_paid);

    // Prevent overpayment
    if (currentPaid + paymentAmount > totalFee) {
      return res.status(400).json({
        message: 'Payment exceeds total fee amount',
      });
    }

    const newPaid = currentPaid + paymentAmount;
    const newRemaining = totalFee - newPaid;

    // Update fee
    await pool.query(
      `
      UPDATE fees
      SET
        paid_amount = $1,
        remaining_fee = $2
      WHERE id = $3
      `,
      [newPaid, newRemaining, payment.fee_id]
    );

    // Approve payment
    await pool.query(
      `
      UPDATE payments
      SET status = 'approved'
      WHERE id = $1
      `,
      [payment_id]
    );

    res.json({
      message: 'Payment approved successfully',
    });

  } catch (error) {
    console.error(error.message);

    res.status(500).json({
      message: 'Error approving payment',
    });
  }
};

// 👨‍💼 Admin sees pending payments
const getPendingPayments = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT
        p.id,
        p.fee_id,
        p.amount_paid,
        p.payment_date,
        p.status,
        f.student_id,
        f.fee_month,
        s.student_name
      FROM payments p
      JOIN fees f ON p.fee_id = f.id
      JOIN students s ON f.student_id = s.id
      WHERE p.status = 'pending'
      ORDER BY p.payment_date DESC
    `);

    res.json(result.rows);
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ message: 'Error fetching payments' });
  }
};

module.exports = {
  requestPayment,
  approvePayment,
  getPendingPayments,
};