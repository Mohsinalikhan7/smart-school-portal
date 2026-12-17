const pool = require('../config/db');

const getTeacherSubjectClasses = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const result = await pool.query(
      `
      SELECT 
        tsc.id,
        tsc.teacher_id,
        tsc.class_id,
        tsc.subject_id,
        c.class_name,
        s.subject_name
      FROM teacher_subject_classes tsc
      JOIN classes c ON tsc.class_id = c.id
      JOIN subjects s ON tsc.subject_id = s.id
      WHERE tsc.teacher_id = $1
      ORDER BY c.grade ASC, c.section ASC, s.subject_name ASC
      `,
      [teacherId]
    );

    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ message: 'Error fetching teaching assignments' });
  }
};

const assignTeacherSubjectClass = async (req, res) => {
  try {
    const { teacher_id, class_id, subject_id } = req.body;

    if (!teacher_id || !class_id || !subject_id) {
      return res.status(400).json({
        message: 'teacher_id, class_id, and subject_id are required',
      });
    }

    const result = await pool.query(
      `
      INSERT INTO teacher_subject_classes (teacher_id, class_id, subject_id)
      VALUES ($1, $2, $3)
      ON CONFLICT (teacher_id, class_id, subject_id) DO NOTHING
      RETURNING *
      `,
      [teacher_id, class_id, subject_id]
    );

    res.status(201).json({
      message: result.rows.length
        ? 'Teaching assignment added'
        : 'Teaching assignment already exists',
      assignment: result.rows[0] ?? null,
    });
  } catch (error) {
    res.status(500).json({ message: 'Error assigning teaching class' });
  }
};

const removeTeacherSubjectClass = async (req, res) => {
  try {
    const { id } = req.params;

    await pool.query(
      'DELETE FROM teacher_subject_classes WHERE id = $1',
      [id]
    );

    res.json({ message: 'Teaching assignment removed' });
  } catch (error) {
    res.status(500).json({ message: 'Error removing teaching assignment' });
  }
};

module.exports = {
  getTeacherSubjectClasses,
  assignTeacherSubjectClass,
  removeTeacherSubjectClass,
};