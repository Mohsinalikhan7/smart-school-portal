const pool = require('../config/db');

const getPakistanDate = () => {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Karachi',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date());
};

const markAttendance = async (req, res) => {
  try {
    const { student_id, status, remarks } = req.body;

    const today = getPakistanDate();

    if (!student_id || !status) {
      return res.status(400).json({
        message: 'student_id and status are required',
      });
    }

    const validStatus = ['Present', 'Absent'];

    if (!validStatus.includes(status)) {
      return res.status(400).json({
        message: 'Status must be Present or Absent',
      });
    }

    const studentCheck = await pool.query(
      `
      SELECT id
      FROM students
      WHERE id = $1
      AND is_active = true
      `,
      [student_id]
    );

    if (studentCheck.rows.length === 0) {
      return res.status(404).json({
        message: 'Active student not found',
      });
    }

    const existing = await pool.query(
      `
      SELECT id
      FROM attendance
      WHERE student_id = $1
      AND attendance_date = $2::DATE
      `,
      [student_id, today]
    );

    // UPDATE EXISTING
    if (existing.rows.length > 0) {
      const updated = await pool.query(
        `
        UPDATE attendance
        SET
          status = $1,
          remarks = $2
        WHERE student_id = $3
        AND attendance_date = $4::DATE
        RETURNING
          id,
          student_id,
          TO_CHAR(attendance_date, 'YYYY-MM-DD') AS attendance_date,
          status,
          remarks
        `,
        [status, remarks || null, student_id, today]
      );

      return res.status(200).json({
        message: 'Attendance updated successfully',
        attendance: updated.rows[0],
      });
    }

    // INSERT NEW
    const result = await pool.query(
      `
      INSERT INTO attendance (
        student_id,
        attendance_date,
        status,
        remarks
      )
      VALUES ($1, $2::DATE, $3, $4)
      RETURNING
        id,
        student_id,
        TO_CHAR(attendance_date, 'YYYY-MM-DD') AS attendance_date,
        status,
        remarks
      `,
      [student_id, today, status, remarks || null]
    );

    res.status(201).json({
      message: 'Attendance marked successfully',
      attendance: result.rows[0],
    });
  } catch (error) {
    console.error('Error marking attendance:', error.message);

    res.status(500).json({
      message: 'Server error while marking attendance',
      error: error.message,
    });
  }
};

const getAssignedStudents = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const result = await pool.query(
      `
      SELECT DISTINCT
        s.id,
        s.student_name,
        s.roll_no,
        s.class_id,
        c.class_name
      FROM teacher_classes tc
      JOIN classes c ON tc.class_id = c.id
      JOIN students s ON s.class_id = c.id
      WHERE tc.teacher_id = $1
        AND s.is_active = true
      ORDER BY s.student_name ASC
      `,
      [teacherId]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching assigned students:', error.message);

    res.status(500).json({
      message: 'Server error while fetching assigned students',
      error: error.message,
    });
  }
};

const getAttendance = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT
        a.id,
        a.student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        TO_CHAR(a.attendance_date, 'YYYY-MM-DD') AS attendance_date,
        a.status,
        a.remarks
      FROM attendance a
      JOIN students s ON a.student_id = s.id
      JOIN classes c ON s.class_id = c.id
      WHERE s.is_active = true
      ORDER BY LOWER(s.student_name) ASC
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching attendance:', error.message);

    res.status(500).json({
      message: 'Server error while fetching attendance',
      error: error.message,
    });
  }
};

const getTeacherAttendanceHistory = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const result = await pool.query(
      `
      SELECT
        a.id,
        a.student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        TO_CHAR(a.attendance_date, 'YYYY-MM-DD') AS attendance_date,
        a.status,
        a.remarks
      FROM attendance a
      JOIN students s ON a.student_id = s.id
      JOIN classes c ON s.class_id = c.id
      JOIN teacher_classes tc ON c.id = tc.class_id
      WHERE tc.teacher_id = $1
        AND s.is_active = true
      ORDER BY LOWER(s.student_name) ASC
      `,
      [teacherId]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error(
      'Error fetching teacher attendance history:',
      error.message
    );

    res.status(500).json({
      message: 'Server error while fetching teacher attendance history',
      error: error.message,
    });
  }
};

const getStudentAttendance = async (req, res) => {
  try {
    const { id } = req.params;

    const result = await pool.query(
      `
      SELECT
        a.id,
        a.student_id,
        s.student_name,
        s.roll_no,
        c.class_name,
        TO_CHAR(a.attendance_date, 'YYYY-MM-DD') AS attendance_date,
        a.status,
        a.remarks
      FROM attendance a
      JOIN students s ON a.student_id = s.id
      JOIN classes c ON s.class_id = c.id
      WHERE a.student_id = $1
        AND s.is_active = true
      ORDER BY a.attendance_date DESC
      `,
      [id]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching student attendance:', error.message);

    res.status(500).json({
      message: 'Server error while fetching student attendance',
      error: error.message,
    });
  }
};

const getTodayAttendanceForTeacher = async (req, res) => {
  try {
    const { teacherId } = req.params;

    const today = getPakistanDate();

    const result = await pool.query(
      `
      SELECT
        a.student_id,
        a.status,
        a.remarks,
        TO_CHAR(a.attendance_date, 'YYYY-MM-DD') AS attendance_date
      FROM attendance a
      JOIN students s ON a.student_id = s.id
      JOIN teacher_classes tc ON s.class_id = tc.class_id
      WHERE tc.teacher_id = $1
        AND s.is_active = true
        AND a.attendance_date = $2::DATE
      `,
      [teacherId, today]
    );

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching today attendance:', error.message);

    res.status(500).json({
      message: 'Server error while fetching today attendance',
      error: error.message,
    });
  }
};

const deleteStudentAttendance = async (req, res) => {
  try {
    const { studentId } = req.params;

    const result = await pool.query(
      `
      DELETE FROM attendance
      WHERE student_id = $1
      RETURNING *
      `,
      [studentId]
    );

    if (result.rowCount === 0) {
      return res.status(404).json({
        message: 'No attendance records found for this student',
      });
    }

    res.status(200).json({
      message: 'Student attendance deleted successfully',
      deletedCount: result.rowCount,
    });
  } catch (error) {
    console.error('Error deleting student attendance:', error.message);

    res.status(500).json({
      message: 'Server error while deleting student attendance',
      error: error.message,
    });
  }
};

const deleteAllAttendance = async (req, res) => {
  try {
    const result = await pool.query(`
      DELETE FROM attendance
      RETURNING *
    `);

    res.status(200).json({
      message: 'All attendance records deleted successfully',
      deletedCount: result.rowCount,
    });
  } catch (error) {
    console.error('Error deleting all attendance:', error.message);

    res.status(500).json({
      message: 'Server error while deleting all attendance',
      error: error.message,
    });
  }
};

module.exports = {
  markAttendance,
  getAttendance,
  getStudentAttendance,
  getAssignedStudents,
  getTeacherAttendanceHistory,
  getTodayAttendanceForTeacher,
  deleteAllAttendance,
  deleteStudentAttendance,
};