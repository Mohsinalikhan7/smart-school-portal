const express = require('express');
const router = express.Router();

const {
  getTodayAttendanceForTeacher,
  markAttendance,
  getAttendance,
  getStudentAttendance,
  getAssignedStudents,
  getTeacherAttendanceHistory,
  deleteStudentAttendance,
  deleteAllAttendance,
} = require('../controllers/attendanceController');

router.get('/students/:teacherId', getAssignedStudents);
router.get('/history/:teacherId', getTeacherAttendanceHistory);
router.get('/today/:teacherId', getTodayAttendanceForTeacher);
router.get('/student/:id', getStudentAttendance);
router.get('/', getAttendance);

router.post('/', markAttendance);

router.delete('/student/:studentId', deleteStudentAttendance);
router.delete('/', deleteAllAttendance);

module.exports = router;