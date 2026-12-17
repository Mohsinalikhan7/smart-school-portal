const express = require('express');
const router = express.Router();

const {
  getAllNotifications,
  getNotificationCount,
  createNotification,
  deleteNotification,
} = require('../controllers/notificationController');

// ================= GET ALL NOTIFICATIONS =================
router.get('/', getAllNotifications);

// ================= GET NOTIFICATION COUNT =================
router.get('/count', getNotificationCount);

// ================= CREATE NOTIFICATION =================
router.post('/', createNotification);

// ================= DELETE NOTIFICATION =================
router.delete('/:id', deleteNotification);

module.exports = router;