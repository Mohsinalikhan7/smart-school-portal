const pool = require('../config/db');

const getAdminAnalytics = async (req, res) => {
  try {

    const students = await pool.query(
      `SELECT COUNT(*) FROM students WHERE is_active = true`
    );

    const teachers = await pool.query(
      `SELECT COUNT(*) FROM teachers WHERE is_active = true`
    );

    const pendingPayments = await pool.query(
      `SELECT COUNT(*) FROM payments WHERE status = 'pending'`
    );

    const totalCollected = await pool.query(`
      SELECT COALESCE(SUM(amount_paid), 0) AS monthly_collection
      FROM payments
      WHERE status = 'approved'
      AND DATE_TRUNC('month', payment_date) =
          DATE_TRUNC('month', CURRENT_DATE)
    `);

    res.json({
      total_students: students.rows[0].count,
      total_teachers: teachers.rows[0].count,
      pending_payments: pendingPayments.rows[0].count,
      monthly_collection:
          totalCollected.rows[0].monthly_collection,
    });

  } catch (error) {
    console.error(error.message);

    res.status(500).json({
      message: 'Error fetching dashboard analytics',
    });
  }
};

module.exports = {
  getAdminAnalytics,
};