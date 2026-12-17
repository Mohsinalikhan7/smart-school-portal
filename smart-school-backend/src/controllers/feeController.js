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

// CREATE FEE MANUALLY USING ROLL NO
const createFee = async (req, res) => {
  try {
    const {
      roll_no,
      total_fee,
      paid_amount,
      fee_date,
      fee_month,
      due_date,
    } = req.body;

    if (!roll_no || total_fee == null || !fee_month) {
      return res.status(400).json({
        message: 'roll_no, total_fee, and fee_month are required',
      });
    }

    if (Number(total_fee) <= 0) {
      return res.status(400).json({
        message: 'total_fee must be greater than 0',
      });
    }

    const finalPaidAmount = Number(paid_amount ?? 0);

    if (finalPaidAmount < 0) {
      return res.status(400).json({
        message: 'paid_amount cannot be negative',
      });
    }

    if (finalPaidAmount > Number(total_fee)) {
      return res.status(400).json({
        message: 'paid_amount cannot be greater than total_fee',
      });
    }

    const studentResult = await pool.query(
      `
      SELECT id
      FROM students
      WHERE roll_no = $1
        AND is_active = true
      `,
      [roll_no]
    );

    if (studentResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Student not found with this roll number',
      });
    }

    const studentId = studentResult.rows[0].id;
    const cleanFeeMonth = fee_month.trim();
    const finalFeeDate = fee_date || getPakistanDate();
    const finalDueDate = due_date || finalFeeDate;
    const remainingFee = Number(total_fee) - finalPaidAmount;

    const checkFee = await pool.query(
      `
      SELECT id
      FROM fees
      WHERE student_id = $1
        AND LOWER(fee_month) = LOWER($2)
      `,
      [studentId, cleanFeeMonth]
    );

    if (checkFee.rows.length > 0) {
      return res.status(400).json({
        message: 'Fee for this student and month already exists',
      });
    }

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
      VALUES ($1, $2, $3, $4, $5::DATE, $6, $7::DATE)
      RETURNING *;
      `,
      [
        studentId,
        total_fee,
        finalPaidAmount,
        remainingFee,
        finalFeeDate,
        cleanFeeMonth,
        finalDueDate,
      ]
    );

    res.status(201).json({
      message: 'Fee record created successfully',
      fee: result.rows[0],
    });
  } catch (error) {
    console.error('Error creating fee:', error.message);
    res.status(500).json({
      message: 'Server error while creating fee',
      error: error.message,
    });
  }
};

// GET FEES BY STUDENT DATABASE ID
const getStudentFees = async (req, res) => {
  try {
    const { id } = req.params;

    const result = await pool.query(
      `
      SELECT 
        f.id,
        f.student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        f.total_fee,
        f.paid_amount,
        f.remaining_fee,
        TO_CHAR(f.fee_date, 'YYYY-MM-DD') AS fee_date,
        COALESCE(f.fee_month, 'Current Month') AS fee_month,
        TO_CHAR(f.due_date, 'YYYY-MM-DD') AS due_date,
        COALESCE(
          SUM(
            CASE 
              WHEN p.status = 'pending' THEN p.amount_paid
              ELSE 0
            END
          ), 0
        ) AS pending_amount
      FROM fees f
      JOIN students s ON s.id = f.student_id
      LEFT JOIN classes c ON c.id = s.class_id
      LEFT JOIN payments p ON p.fee_id = f.id
      WHERE f.student_id = $1
        AND s.is_active = true
      GROUP BY 
        f.id,
        s.student_name,
        s.roll_no,
        c.class_name
      ORDER BY f.due_date DESC, f.id DESC;
      `,
      [id]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching fees:', error.message);
    res.status(500).json({
      message: 'Server error while fetching fees',
      error: error.message,
    });
  }
};

// GET FEES BY ROLL NO
const getStudentFeesByRollNo = async (req, res) => {
  try {
    const { roll_no } = req.params;

    const result = await pool.query(
      `
      SELECT 
        f.id,
        f.student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        f.total_fee,
        f.paid_amount,
        f.remaining_fee,
        TO_CHAR(f.fee_date, 'YYYY-MM-DD') AS fee_date,
        COALESCE(f.fee_month, 'Current Month') AS fee_month,
        TO_CHAR(f.due_date, 'YYYY-MM-DD') AS due_date,
        COALESCE(
          SUM(
            CASE 
              WHEN p.status = 'pending' THEN p.amount_paid
              ELSE 0
            END
          ), 0
        ) AS pending_amount
      FROM fees f
      JOIN students s ON s.id = f.student_id
      LEFT JOIN classes c ON c.id = s.class_id
      LEFT JOIN payments p ON p.fee_id = f.id
      WHERE s.roll_no = $1
        AND s.is_active = true
      GROUP BY 
        f.id,
        s.student_name,
        s.roll_no,
        c.class_name
      ORDER BY f.due_date DESC, f.id DESC;
      `,
      [roll_no]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching fees by roll no:', error.message);
    res.status(500).json({
      message: 'Server error while fetching fees by roll number',
      error: error.message,
    });
  }
};

// GENERATE MONTHLY FEES FOR ALL ACTIVE STUDENTS
const generateMonthlyFees = async (req, res) => {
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
        $2,
        $3::DATE
      FROM students s
      WHERE s.is_active = true
      AND NOT EXISTS (
        SELECT 1
        FROM fees f
        WHERE f.student_id = s.id
          AND LOWER(f.fee_month) = LOWER($2)
      )
      RETURNING *;
      `,
      [feeDate, feeMonth, dueDate]
    );

    res.status(201).json({
      message: `${result.rowCount} fees generated successfully`,
      fees: result.rows,
    });
  } catch (error) {
    console.error('Error generating monthly fees:', error.message);
    res.status(500).json({
      message: 'Server error while generating monthly fees',
      error: error.message,
    });
  }
};

module.exports = {
  createFee,
  getStudentFees,
  getStudentFeesByRollNo,
  generateMonthlyFees,
};