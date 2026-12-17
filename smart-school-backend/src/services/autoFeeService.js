const pool = require('../config/db');

const getPakistanDate = () => {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Karachi',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date());
};

const getPakistanMonthName = () => {
  return new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Karachi',
    month: 'long',
  }).format(new Date());
};

const autoGenerateMonthlyFees = async () => {
  try {
    const feeMonth = getPakistanMonthName();
    const feeDate = getPakistanDate();

    const now = new Date();
    const dueDateObj = new Date(now.getFullYear(), now.getMonth(), 29);

    const dueDate = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Asia/Karachi',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(dueDateObj);

    const result = await pool.query(
      `
      INSERT INTO fees (
        student_id,
        total_fee,
        paid_amount,
        remaining_fee,
        fee_date,
        fee_month,
        due_date
      )
      SELECT
        s.id,
        5000,
        0,
        5000,
        $1::DATE,
        $2::VARCHAR,
        $3::DATE
      FROM students s
      WHERE COALESCE(s.is_active, true) = true
      AND NOT EXISTS (
        SELECT 1
        FROM fees f
        WHERE f.student_id = s.id
        AND LOWER(f.fee_month) = LOWER($2::VARCHAR)
      )
      RETURNING *;
      `,
      [feeDate, feeMonth, dueDate]
    );

    console.log(
      `✅ Auto Fee Service: ${result.rowCount} monthly fees generated`
    );
  } catch (error) {
    console.error('❌ Auto Fee Service Error:', error.message);
  }
};

module.exports = {
  autoGenerateMonthlyFees,
};