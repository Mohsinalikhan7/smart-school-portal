const pool = require('../config/db');

// ===============================
// GET TEACHER CLASSES
// ===============================
const getTeacherClasses = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const result = await pool.query(
      `
      SELECT *
      FROM teacher_classes
      WHERE teacher_id = $1
      ORDER BY class_id ASC
      `,
      [teacherId]
    );

    res.status(200).json(result.rows);

  } catch (error) {

    console.error('Error fetching teacher classes:', error.message);

    res.status(500).json({
      message: 'Error fetching teacher classes',
    });
  }
};

// ===============================
// ASSIGN CLASS TO TEACHER
// ===============================
const assignClassToTeacher = async (req, res) => {
  try {

    const { teacher_id, class_id } = req.body;

    if (!teacher_id || !class_id) {
      return res.status(400).json({
        message: 'teacher_id and class_id are required',
      });
    }

    // Check if class already assigned
    const classCheck = await pool.query(
      `
      SELECT tc.*, t.teacher_name
      FROM teacher_classes tc
      JOIN teachers t ON tc.teacher_id = t.id
      WHERE tc.class_id = $1
      AND tc.teacher_id != $2
      `,
      [class_id, teacher_id]
    );

    if (classCheck.rows.length > 0) {
      return res.status(400).json({
        message: `This class is already assigned to ${classCheck.rows[0].teacher_name}`,
      });
    }

    // Check teacher existing assignment
    const teacherCheck = await pool.query(
      `
      SELECT *
      FROM teacher_classes
      WHERE teacher_id = $1
      `,
      [teacher_id]
    );

    let result;

    if (teacherCheck.rows.length > 0) {

      result = await pool.query(
        `
        UPDATE teacher_classes
        SET class_id = $1
        WHERE teacher_id = $2
        RETURNING *;
        `,
        [class_id, teacher_id]
      );

    } else {

      result = await pool.query(
        `
        INSERT INTO teacher_classes
        (teacher_id, class_id)
        VALUES ($1, $2)
        RETURNING *;
        `,
        [teacher_id, class_id]
      );
    }

    res.status(200).json({
      message: 'Class assignment updated successfully',
      assignment: result.rows[0],
    });

  } catch (error) {

    console.error('Error assigning class:', error.message);

    if (error.code === '23505') {
      return res.status(400).json({
        message: 'Duplicate assignment is not allowed',
      });
    }

    res.status(500).json({
      message: 'Error assigning class',
      error: error.message,
    });
  }
};

// ===============================
// REMOVE ASSIGNMENT
// ===============================
const removeTeacherClass = async (req, res) => {
  try {

    const { id } = req.params;

    await pool.query(
      `
      DELETE FROM teacher_classes
      WHERE id = $1
      `,
      [id]
    );

    res.status(200).json({
      message: 'Class assignment removed',
    });

  } catch (error) {

    console.error('Error removing assignment:', error.message);

    res.status(500).json({
      message: 'Error removing assignment',
    });
  }
};

// ===============================
// EXPORTS
// ===============================
module.exports = {
  getTeacherClasses,
  assignClassToTeacher,
  removeTeacherClass,
};