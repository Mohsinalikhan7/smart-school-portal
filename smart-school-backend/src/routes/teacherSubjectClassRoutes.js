const express = require('express');
const router = express.Router();

const {
  getTeacherSubjectClasses,
  assignTeacherSubjectClass,
  removeTeacherSubjectClass,
} = require('../controllers/teacherSubjectClassController');

router.get('/:teacherId', getTeacherSubjectClasses);
router.post('/', assignTeacherSubjectClass);
router.delete('/:id', removeTeacherSubjectClass);

module.exports = router;