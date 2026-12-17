const express = require('express');
const router = express.Router();

const {
  createResult,
  getStudentResults,
  getAllResults,
  getClassSubjectResults,
  getTeacherAssignedStudents,
  bulkSaveResults,
} = require('../controllers/resultController');

router.get('/', getAllResults);

router.get(
  '/teacher/:teacherId/students',
  getTeacherAssignedStudents
);

router.get('/student/:id', getStudentResults);

router.get(
  '/class/:classId/subject/:subject',
  getClassSubjectResults
);

router.post('/', createResult);

// ✅ BULK SAVE ROUTE
router.post('/bulk', bulkSaveResults);

module.exports = router;