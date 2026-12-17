const pool = require('../config/db');

const createResult = async (req, res) => {
  try {
    const {
      roll_no,
      student_id,
      teacher_id,
      teacher_subject_class_id,
      subject,
      exam_type,
      marks,
    } = req.body;

    if (!teacher_id || !exam_type || marks == null) {
      return res.status(400).json({
        message: 'teacher_id, exam_type, and marks are required',
      });
    }

    const allowedExamTypes = ['first_term', 'second_term', 'final_exam'];

    if (!allowedExamTypes.includes(exam_type)) {
      return res.status(400).json({ message: 'Invalid exam type' });
    }

    if (Number(marks) < 0 || Number(marks) > 100) {
      return res.status(400).json({
        message: 'Marks must be between 0 and 100',
      });
    }

    let studentResult;

    if (roll_no) {
      studentResult = await pool.query(
        `SELECT id, class_id FROM students WHERE roll_no = $1 AND is_active = true`,
        [roll_no]
      );
    } else if (student_id) {
      studentResult = await pool.query(
        `SELECT id, class_id FROM students WHERE id = $1 AND is_active = true`,
        [student_id]
      );
    } else {
      return res.status(400).json({
        message: 'roll_no or student_id is required',
      });
    }

    if (studentResult.rows.length === 0) {
      return res.status(404).json({ message: 'Student not found' });
    }

    const realStudentId = studentResult.rows[0].id;
    const studentClassId = studentResult.rows[0].class_id;

    let cleanSubject;

    if (teacher_subject_class_id) {
      const assignmentResult = await pool.query(
        `
        SELECT 
          tsc.id,
          tsc.teacher_id,
          tsc.class_id,
          s.subject_name
        FROM teacher_subject_classes tsc
        JOIN subjects s ON s.id = tsc.subject_id
        WHERE tsc.id = $1
          AND tsc.teacher_id = $2
        `,
        [teacher_subject_class_id, teacher_id]
      );

      if (assignmentResult.rows.length === 0) {
        return res.status(403).json({
          message: 'This subject/class is not assigned to this teacher',
        });
      }

      if (Number(assignmentResult.rows[0].class_id) !== Number(studentClassId)) {
        return res.status(400).json({
          message: 'Selected student does not belong to this assigned class',
        });
      }

      cleanSubject = assignmentResult.rows[0].subject_name.trim().toLowerCase();
    } else if (subject) {
      cleanSubject = subject.trim().toLowerCase();
    } else {
      return res.status(400).json({
        message: 'teacher_subject_class_id or subject is required',
      });
    }

    const existing = await pool.query(
      `SELECT * FROM grades WHERE student_id = $1 AND subject = $2`,
      [realStudentId, cleanSubject]
    );

    if (existing.rows.length > 0) {
      const result = await pool.query(
        `
        UPDATE grades
        SET ${exam_type} = $1,
            teacher_id = $2
        WHERE student_id = $3 AND subject = $4
        RETURNING *;
        `,
        [marks, teacher_id, realStudentId, cleanSubject]
      );

      return res.status(200).json({
        message: 'Result updated successfully',
        result: result.rows[0],
      });
    }

    const result = await pool.query(
      `
      INSERT INTO grades (
        student_id,
        teacher_id,
        subject,
        ${exam_type}
      )
      VALUES ($1, $2, $3, $4)
      RETURNING *;
      `,
      [realStudentId, teacher_id, cleanSubject, marks]
    );

    res.status(201).json({
      message: 'Result added successfully',
      result: result.rows[0],
    });
  } catch (error) {
    console.error('Error creating result:', error);
    res.status(500).json({
      message: 'Server error while creating result',
      error: error.message,
    });
  }
};

const getStudentResults = async (req, res) => {
  try {
    const { id } = req.params;

    const result = await pool.query(
      `SELECT * FROM grades WHERE student_id = $1 ORDER BY id DESC`,
      [id]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    res.status(500).json({
      message: 'Server error while fetching student results',
      error: error.message,
    });
  }
};

const getAllResults = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT 
        g.*,
        s.student_name,
        s.roll_no,
        c.class_name,
        t.teacher_name
      FROM grades g
      LEFT JOIN students s ON g.student_id = s.id
      LEFT JOIN classes c ON s.class_id = c.id
      LEFT JOIN teachers t ON g.teacher_id = t.id
      ORDER BY g.id DESC;
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    res.status(500).json({
      message: 'Server error while fetching all results',
      error: error.message,
    });
  }
};

const getClassSubjectResults = async (req, res) => {
  try {
    const { classId, subject } = req.params;
    const cleanSubject = subject.trim().toLowerCase();

    const result = await pool.query(
      `
      SELECT
        s.id AS student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        g.subject,
        g.first_term,
        g.second_term,
        g.final_exam
      FROM students s
      LEFT JOIN classes c ON s.class_id = c.id
      LEFT JOIN grades g
        ON s.id = g.student_id
        AND LOWER(g.subject) = $2
      WHERE s.class_id = $1
        AND s.is_active = true
      ORDER BY s.roll_no ASC;
      `,
      [classId, cleanSubject]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    res.status(500).json({
      message: 'Server error while fetching class subject results',
      error: error.message,
    });
  }
};

const getTeacherAssignedStudents = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const result = await pool.query(
      `
      SELECT DISTINCT
        s.id,
        s.student_name,
        s.roll_no,
        s.email,
        s.class_id,
        c.class_name
      FROM students s
      JOIN classes c ON c.id = s.class_id
      JOIN teacher_subject_classes tsc ON tsc.class_id = s.class_id
      WHERE tsc.teacher_id = $1
        AND s.is_active = true
      ORDER BY c.class_name, s.roll_no;
      `,
      [teacherId]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    res.status(500).json({
      message: 'Server error while fetching teacher assigned students',
      error: error.message,
    });
  }
};
const bulkSaveResults = async (req, res) => {
  try {
    const { teacher_id, teacher_subject_class_id, exam_type, results } = req.body;

    if (!teacher_id || !teacher_subject_class_id || !exam_type || !Array.isArray(results)) {
      return res.status(400).json({
        message: 'teacher_id, teacher_subject_class_id, exam_type, and results are required',
      });
    }

    const allowedExamTypes = ['first_term', 'second_term', 'final_exam'];

    if (!allowedExamTypes.includes(exam_type)) {
      return res.status(400).json({ message: 'Invalid exam type' });
    }

    const assignmentResult = await pool.query(
      `
      SELECT tsc.class_id, s.subject_name
      FROM teacher_subject_classes tsc
      JOIN subjects s ON s.id = tsc.subject_id
      WHERE tsc.id = $1 AND tsc.teacher_id = $2
      `,
      [teacher_subject_class_id, teacher_id]
    );

    if (assignmentResult.rows.length === 0) {
      return res.status(403).json({
        message: 'This subject/class is not assigned to this teacher',
      });
    }

    const classId = assignmentResult.rows[0].class_id;
    const subject = assignmentResult.rows[0].subject_name.trim().toLowerCase();

    let savedCount = 0;

    for (const item of results) {
      const studentId = item.student_id;
      const marks = item.marks;

      if (!studentId || marks == null || marks === '') continue;

      if (Number(marks) < 0 || Number(marks) > 100) {
        return res.status(400).json({
          message: `Invalid marks for student ID ${studentId}`,
        });
      }

      const studentCheck = await pool.query(
        `SELECT id FROM students WHERE id = $1 AND class_id = $2 AND is_active = true`,
        [studentId, classId]
      );

      if (studentCheck.rows.length === 0) continue;

      const existing = await pool.query(
        `SELECT id FROM grades WHERE student_id = $1 AND subject = $2`,
        [studentId, subject]
      );

      if (existing.rows.length > 0) {
        await pool.query(
          `
          UPDATE grades
          SET ${exam_type} = $1,
              teacher_id = $2
          WHERE student_id = $3 AND subject = $4
          `,
          [marks, teacher_id, studentId, subject]
        );
      } else {
        await pool.query(
          `
          INSERT INTO grades (
            student_id,
            teacher_id,
            subject,
            ${exam_type}
          )
          VALUES ($1, $2, $3, $4)
          `,
          [studentId, teacher_id, subject, marks]
        );
      }

      savedCount++;
    }

    res.status(200).json({
      message: `${savedCount} results saved successfully`,
    });
  } catch (error) {
    console.error('Bulk result save error:', error);
    res.status(500).json({
      message: 'Server error while saving results',
      error: error.message,
    });
  }
};

module.exports = {
  createResult,
  getStudentResults,
  getAllResults,
  getClassSubjectResults,
  getTeacherAssignedStudents,
  bulkSaveResults,
};