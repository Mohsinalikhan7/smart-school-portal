const express = require('express');
const router = express.Router();

const {
  getTeacherClasses,
  assignClassToTeacher,
  removeTeacherClass,
} = require('../controllers/teacherClassController');

router.get('/:teacherId', getTeacherClasses);
router.post('/', assignClassToTeacher);
router.delete('/:id', removeTeacherClass);

module.exports = router;