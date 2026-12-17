const pool = require('../config/db');
const admin = require('../config/firebaseAdmin');

const getAllTeachers = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT 
        t.id,
        t.teacher_name,
        t.email,
        t.phone,
        t.subject,
        t.gender,
        COALESCE(c.class_name, 'Not Assigned') AS assigned_class
      FROM teachers t
      LEFT JOIN teacher_classes tc ON t.id = tc.teacher_id
      LEFT JOIN classes c ON tc.class_id = c.id
      WHERE t.is_active = true
      ORDER BY t.id ASC
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching teachers:', error.message);
    res.status(500).json({
      message: 'Error fetching teachers',
      error: error.message,
    });
  }
};

const createTeacher = async (req, res) => {
  try {
    const {
      teacher_name,
      email,
      password,
      phone,
      subject,
      gender,
    } = req.body;

    if (!teacher_name || !email || !password) {
      return res.status(400).json({
        message: 'Teacher name, email and password are required',
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        message: 'Password must be at least 6 characters',
      });
    }

    const cleanEmail = email.trim().toLowerCase();

    // =========================
    // CHECK EMAIL IN DATABASE
    // =========================
    const emailCheck = await pool.query(
      `
      SELECT email FROM admins
      WHERE LOWER(email) = $1

      UNION

      SELECT email FROM teachers
      WHERE LOWER(email) = $1
      AND is_active = true

      UNION

      SELECT email FROM students
      WHERE LOWER(email) = $1
      AND is_active = true
      `,
      [cleanEmail]
    );

    if (emailCheck.rows.length > 0) {
      return res.status(400).json({
        message: 'This email is already used by another account',
      });
    }

    // =========================
    // CREATE FIREBASE USER
    // =========================
    let firebaseUser;

    try {
      firebaseUser = await admin.auth().createUser({
        email: cleanEmail,
        password,
        displayName: teacher_name,
        disabled: false,
      });
    } catch (firebaseError) {
      console.error(
        'Firebase teacher create error:',
        firebaseError.message
      );

      return res.status(500).json({
        message: firebaseError.message,
      });
    }

    // =========================
    // SAVE TEACHER IN DATABASE
    // =========================
    const result = await pool.query(
      `
      INSERT INTO teachers
      (
        teacher_name,
        email,
        phone,
        subject,
        gender,
        firebase_uid,
        is_approved,
        is_active
      )
      VALUES ($1,$2,$3,$4,$5,$6,true,true)
      RETURNING *;
      `,
      [
        teacher_name,
        cleanEmail,
        phone || null,
        subject || null,
        gender || null,
        firebaseUser.uid,
      ]
    );

    res.status(201).json({
      message: 'Teacher created successfully',
      teacher: result.rows[0],
    });

  } catch (error) {
    console.error(
      'Error creating teacher:',
      error.message
    );

    res.status(500).json({
      message: 'Error creating teacher',
      error: error.message,
    });
  }
};

const updateTeacher = async (req, res) => {
  try {
    const { id } = req.params;
    const { teacher_name, email, phone, subject, gender } = req.body;

    if (!teacher_name || !email) {
      return res.status(400).json({
        message: 'Teacher name and email are required',
      });
    }

    const cleanEmail = email.trim().toLowerCase();

    const currentTeacher = await pool.query(
      'SELECT * FROM teachers WHERE id = $1',
      [id]
    );

    if (currentTeacher.rows.length === 0) {
      return res.status(404).json({
        message: 'Teacher not found',
      });
    }

    const oldTeacher = currentTeacher.rows[0];

    const emailCheck = await pool.query(
      `
      SELECT email FROM admins
      WHERE LOWER(email) = $1

      UNION

      SELECT email FROM teachers
      WHERE LOWER(email) = $1
        AND id != $2
        AND is_active = true

      UNION

      SELECT email FROM students
      WHERE LOWER(email) = $1
        AND is_active = true
      `,
      [cleanEmail, id]
    );

    if (emailCheck.rows.length > 0) {
      return res.status(400).json({
        message: 'This email is already used by another account',
      });
    }

    try {
      if (oldTeacher.firebase_uid) {
        await admin.auth().updateUser(oldTeacher.firebase_uid, {
          email: cleanEmail,
          displayName: teacher_name,
        });
      } else {
        const firebaseUser = await admin.auth().getUserByEmail(oldTeacher.email);
        await admin.auth().updateUser(firebaseUser.uid, {
          email: cleanEmail,
          displayName: teacher_name,
        });
      }
    } catch (firebaseError) {
      console.error('Firebase teacher update warning:', firebaseError.message);
    }

    const result = await pool.query(
      `
      UPDATE teachers
      SET
        teacher_name = $1,
        email = $2,
        phone = $3,
        subject = $4,
        gender = $5
      WHERE id = $6
      RETURNING *;
      `,
      [
        teacher_name,
        cleanEmail,
        phone || null,
        subject || null,
        gender || null,
        id,
      ]
    );

    res.status(200).json({
      message: 'Teacher updated successfully',
      teacher: result.rows[0],
    });
  } catch (error) {
    console.error('Error updating teacher:', error.message);

    res.status(500).json({
      message: 'Server error while updating teacher',
      error: error.message,
    });
  }
};

const deactivateTeacher = async (req, res) => {
  try {
    const { id } = req.params;

    const teacherResult = await pool.query(
      `
      SELECT *
      FROM teachers
      WHERE id = $1
      `,
      [id]
    );

    if (teacherResult.rows.length === 0) {
      return res.status(404).json({
        message: 'Teacher not found',
      });
    }

    const teacher = teacherResult.rows[0];

    // Delete Firebase account
    try {
      if (teacher.firebase_uid) {
        await admin.auth().deleteUser(teacher.firebase_uid);
      } else {
        const firebaseUser = await admin.auth().getUserByEmail(teacher.email);
        await admin.auth().deleteUser(firebaseUser.uid);
      }
    } catch (firebaseError) {
      console.error(
        'Firebase teacher delete warning:',
        firebaseError.message
      );
    }

    // Remove related assignments
    await pool.query(
      `
      DELETE FROM teacher_classes
      WHERE teacher_id = $1
      `,
      [id]
    );

    await pool.query(
      `
      DELETE FROM teacher_subject_classes
      WHERE teacher_id = $1
      `,
      [id]
    );

    // Keep old results/attendance history safe by setting teacher_id null
    await pool.query(
      `
      UPDATE grades
      SET teacher_id = NULL
      WHERE teacher_id = $1
      `,
      [id]
    );

    // Delete teacher from PostgreSQL
    await pool.query(
      `
      DELETE FROM teachers
      WHERE id = $1
      `,
      [id]
    );

    res.status(200).json({
      message: 'Teacher and Firebase account deleted successfully',
    });
  } catch (error) {
    console.error('Error deleting teacher:', error.message);

    res.status(500).json({
      message: 'Server error while deleting teacher',
      error: error.message,
    });
  }
};
// ================= UPLOAD TEACHER IMAGE =================

const uploadTeacherImage = async (req, res) => {
  try {
    const { id } = req.params;

    if (!req.file) {
      return res.status(400).json({
        message: 'No image uploaded',
      });
    }

    const imagePath =
      `/uploads/teachers/${req.file.filename}`;

    const result = await pool.query(
      `
      UPDATE teachers
      SET profile_image = $1
      WHERE id = $2
      RETURNING *;
      `,
      [imagePath, id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        message: 'Teacher not found',
      });
    }

    res.status(200).json({
      message: 'Teacher profile image uploaded successfully',
      teacher: result.rows[0],
    });

  } catch (error) {
    console.error(
      'Upload teacher image error:',
      error.message
    );

    res.status(500).json({
      message: 'Error uploading teacher image',
      error: error.message,
    });
  }
};

module.exports = {
  getAllTeachers,
  createTeacher,
  updateTeacher,
  deactivateTeacher,
  uploadTeacherImage,
};