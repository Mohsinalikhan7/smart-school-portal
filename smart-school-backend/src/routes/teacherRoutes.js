const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const {
  getAllTeachers,
  createTeacher,
  updateTeacher,
  deactivateTeacher,
  uploadTeacherImage,
} = require('../controllers/teacherController');


// ================= CREATE UPLOAD FOLDER =================

const uploadDir = path.join(
  process.cwd(),
  'uploads',
  'teachers'
);

if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}


// ================= MULTER STORAGE =================

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    fs.mkdirSync(uploadDir, { recursive: true });

    cb(null, uploadDir);
  },

  filename: (req, file, cb) => {
    const uniqueName =
      Date.now() + path.extname(file.originalname);

    cb(null, uniqueName);
  },
});

const upload = multer({ storage });


// ================= ROUTES =================

router.get('/', getAllTeachers);

router.post('/', createTeacher);

router.put('/:id', updateTeacher);

router.delete('/:id', deactivateTeacher);


// ================= TEACHER IMAGE =================

router.post(
  '/:id/upload-image',
  upload.single('profile_image'),
  uploadTeacherImage
);

module.exports = router;