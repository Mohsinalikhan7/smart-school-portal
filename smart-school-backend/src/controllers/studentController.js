const pool = require('../config/db');
const admin = require('../config/firebaseAdmin');

// ================= GET ALL STUDENTS =================
const getAllStudents = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT 
        s.*,
        COALESCE(c.class_name, 'Not Assigned') AS class_name
      FROM students s
      LEFT JOIN classes c ON s.class_id = c.id
      WHERE s.is_active = true
      ORDER BY s.id ASC
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching students:', error.message);
    res.status(500).json({
      message: 'Server error while fetching students',
      error: error.message,
    });
  }
};

// ================= CREATE STUDENT + AUTO FEE =================
const createStudent = async (req, res) => {
  let firebaseUser = null;

  try {
    const {
      student_name,
      gender,
      date_of_birth,
      roll_no,
      phone,
      address,
      admission_date,
      class_id,
      guardian_name,
      guardian_phone,
      email,
      password,
    } = req.body;

    if (!student_name || !roll_no || class_id == null || !email || !password) {
      return res.status(400).json({
        message: 'student_name, roll_no, class_id, email and password are required',
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        message: 'Password must be at least 6 characters',
      });
    }

    const cleanEmail = email.trim().toLowerCase();

    const checkRoll = await pool.query(
      `
      SELECT *
      FROM students
      WHERE roll_no = $1
      AND is_active = true
      `,
      [roll_no]
    );

    if (checkRoll.rows.length > 0) {
      return res.status(400).json({
        message: 'Roll number already exists',
      });
    }

    const emailCheck = await pool.query(
      `
      SELECT email FROM admins WHERE LOWER(email) = $1
      UNION
      SELECT email FROM teachers WHERE LOWER(email) = $1 AND is_active = true
      UNION
      SELECT email FROM students WHERE LOWER(email) = $1 AND is_active = true
      `,
      [cleanEmail]
    );

    if (emailCheck.rows.length > 0) {
      return res.status(400).json({
        message: 'This email is already used',
      });
    }

    try {
      await admin.auth().getUserByEmail(cleanEmail);

      return res.status(400).json({
        message: 'This email already exists in Firebase',
      });
    } catch (_) {
      // Firebase user not found, continue
    }

    firebaseUser = await admin.auth().createUser({
      email: cleanEmail,
      password,
      displayName: student_name,
      disabled: false,
    });

    const studentResult = await pool.query(
      `
      INSERT INTO students
      (
        student_name,
        gender,
        date_of_birth,
        roll_no,
        phone,
        address,
        admission_date,
        class_id,
        guardian_name,
        guardian_phone,
        email,
        firebase_uid,
        is_active
      )
      VALUES
      ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,true)
      RETURNING *;
      `,
      [
        student_name,
        gender || null,
        date_of_birth || null,
        roll_no,
        phone || null,
        address || null,
        admission_date || null,
        class_id,
        guardian_name || null,
        guardian_phone || null,
        cleanEmail,
        firebaseUser.uid,
      ]
    );

    const createdStudent = studentResult.rows[0];

    const feeMonth = new Intl.DateTimeFormat('en-US', {
      timeZone: 'Asia/Karachi',
      month: 'long',
    }).format(new Date());

    const feeDate = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Asia/Karachi',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(new Date());

    const now = new Date();
    const dueDateObj = new Date(now.getFullYear(), now.getMonth(), 29);

    const dueDate = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Asia/Karachi',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(dueDateObj);

    await pool.query(
      `
      INSERT INTO fees
      (
        student_id,
        total_fee,
        paid_amount,
        remaining_fee,
        fee_date,
        fee_month,
        due_date
      )
      VALUES
      ($1, 5000, 0, 5000, $2::DATE, $3::VARCHAR, $4::DATE)
      `,
      [createdStudent.id, feeDate, feeMonth, dueDate]
    );

    res.status(201).json({
      message: 'Student created successfully and fee generated',
      student: createdStudent,
    });
  } catch (error) {
    console.error('Error creating student:', error.message);

    if (firebaseUser) {
      try {
        await admin.auth().deleteUser(firebaseUser.uid);
      } catch (_) {}
    }

    res.status(500).json({
      message: 'Server error while creating student',
      error: error.message,
    });
  }
};

// ================= UPDATE STUDENT =================
const updateStudent = async (req, res) => {
  try {
    const { id } = req.params;

    const {
      student_name,
      gender,
      date_of_birth,
      roll_no,
      phone,
      address,
      admission_date,
      class_id,
      guardian_name,
      guardian_phone,
      email,
    } = req.body;

    if (!student_name || !roll_no || class_id == null) {
      return res.status(400).json({
        message: 'student_name, roll_no and class_id are required',
      });
    }

    const cleanEmail = email ? email.trim().toLowerCase() : null;

    const checkRoll = await pool.query(
      `
      SELECT *
      FROM students
      WHERE roll_no = $1
      AND id != $2
      AND is_active = true
      `,
      [roll_no, id]
    );

    if (checkRoll.rows.length > 0) {
      return res.status(400).json({
        message: 'Roll number already exists',
      });
    }

    if (cleanEmail) {
      const checkEmail = await pool.query(
        `
        SELECT email FROM admins WHERE LOWER(email) = $1
        UNION
        SELECT email FROM teachers WHERE LOWER(email) = $1 AND is_active = true
        UNION
        SELECT email FROM students WHERE LOWER(email) = $1 AND id != $2 AND is_active = true
        `,
        [cleanEmail, id]
      );

      if (checkEmail.rows.length > 0) {
        return res.status(400).json({
          message: 'This email is already used',
        });
      }
    }

    const result = await pool.query(
      `
      UPDATE students
      SET
        student_name = $1,
        gender = $2,
        date_of_birth = $3,
        roll_no = $4,
        phone = $5,
        address = $6,
        admission_date = $7,
        class_id = $8,
        guardian_name = $9,
        guardian_phone = $10,
        email = $11
      WHERE id = $12
      RETURNING *;
      `,
      [
        student_name,
        gender || null,
        date_of_birth || null,
        roll_no,
        phone || null,
        address || null,
        admission_date || null,
        class_id,
        guardian_name || null,
        guardian_phone || null,
        cleanEmail,
        id,
      ]
    );

    res.status(200).json({
      message: 'Student updated successfully',
      student: result.rows[0],
    });
  } catch (error) {
    console.error('Error updating student:', error.message);
    res.status(500).json({
      message: 'Server error while updating student',
      error: error.message,
    });
  }
};

// ================= DEACTIVATE STUDENT =================
const deactivateStudent = async (req, res) => {
  try {
    const { id } = req.params;

    const studentResult = await pool.query(
      `
      SELECT *
      FROM students
      WHERE id = $1
      `,
      [id]
    );

    if (studentResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Student not found',
      });
    }

    const student = studentResult.rows[0];

    try {
      if (student.firebase_uid) {
        await admin.auth().deleteUser(student.firebase_uid);
      }
    } catch (firebaseError) {
      console.error('Firebase delete warning:', firebaseError.message);
    }

    const result = await pool.query(
      `
      UPDATE students
      SET is_active = false
      WHERE id = $1
      RETURNING *;
      `,
      [id]
    );

    res.status(200).json({
      message: 'Student deactivated successfully',
      student: result.rows[0],
    });
  } catch (error) {
    console.error('Error deactivating student:', error.message);
    res.status(500).json({
      message: 'Server error while deactivating student',
      error: error.message,
    });
  }
};

// ================= UPLOAD STUDENT IMAGE =================
const uploadStudentImage = async (req, res) => {
  try {
    const { id } = req.params;

    if (!req.file) {
      return res.status(400).json({
        message: 'No image uploaded',
      });
    }

    const imagePath = `/uploads/students/${req.file.filename}`;

    const result = await pool.query(
      `
      UPDATE students
      SET profile_image = $1
      WHERE id = $2
      RETURNING *;
      `,
      [imagePath, id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        message: 'Student not found',
      });
    }

    res.status(200).json({
      message: 'Profile image uploaded successfully',
      student: result.rows[0],
    });
  } catch (error) {
    console.error('Upload student image error:', error.message);
    res.status(500).json({
      message: 'Error uploading image',
      error: error.message,
    });
  }
};

module.exports = {
  getAllStudents,
  createStudent,
  updateStudent,
  deactivateStudent,
  uploadStudentImage,
};