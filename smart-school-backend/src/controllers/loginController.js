const pool = require('../config/db');

const loginUser = async (req, res) => {
  try {
    const { email } = req.body;

    if (!email) {
      return res.status(400).json({
        message: 'Email is required',
      });
    }

    const cleanEmail = email.trim().toLowerCase();

    // ================= ADMIN =================
    const adminResult = await pool.query(
      `
      SELECT id, name, email
      FROM admins
      WHERE LOWER(email) = $1
      `,
      [cleanEmail]
    );

    if (adminResult.rows.length > 0) {
      return res.status(200).json({
        message: 'Admin login successful',
        role: 'admin',
        user: adminResult.rows[0],
      });
    }

    // ================= TEACHER =================
    const teacherResult = await pool.query(
      `
      SELECT id, teacher_name, email, subject, phone, gender
      FROM teachers
      WHERE LOWER(email) = $1
        AND is_active = true
      `,
      [cleanEmail]
    );

    if (teacherResult.rows.length > 0) {
      return res.status(200).json({
        message: 'Teacher login successful',
        role: 'teacher',
        user: teacherResult.rows[0],
      });
    }

    // ================= STUDENT =================
    const studentResult = await pool.query(
      `
      SELECT 
        s.id,
        s.student_name,
        s.email,
        s.roll_no,
        s.class_id,
        c.class_name
      FROM students s
      LEFT JOIN classes c ON c.id = s.class_id
      WHERE LOWER(s.email) = $1
        AND s.is_active = true
      `,
      [cleanEmail]
    );

    if (studentResult.rows.length > 0) {
      return res.status(200).json({
        message: 'Student login successful',
        role: 'student',
        user: studentResult.rows[0],
      });
    }

    return res.status(404).json({
      message: 'User exists in Firebase but role not found in database',
    });
  } catch (error) {
    console.error('LOGIN ERROR:', error.message);

    res.status(500).json({
      message: 'Server error during login',
      error: error.message,
    });
  }
};

module.exports = {
  loginUser,
};