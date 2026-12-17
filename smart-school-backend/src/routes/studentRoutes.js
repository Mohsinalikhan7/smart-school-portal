const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const {
  getAllStudents,
  createStudent,
  updateStudent,
  deactivateStudent,
  uploadStudentImage,
} = require('../controllers/studentController');

const uploadDir = path.join(process.cwd(), 'uploads', 'students');

if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    fs.mkdirSync(uploadDir, { recursive: true });
    cb(null, uploadDir);
  },

  filename: (req, file, cb) => {
    const uniqueName = Date.now() + path.extname(file.originalname);
    cb(null, uniqueName);
  },
});

const upload = multer({ storage });

router.get('/', getAllStudents);
router.post('/', createStudent);
router.put('/:id', updateStudent);
router.delete('/:id', deactivateStudent);

router.post(
  '/:id/upload-image',
  upload.single('profile_image'),
  uploadStudentImage
);

module.exports = router;