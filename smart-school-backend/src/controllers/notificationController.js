const pool = require('../config/db');

// ================= GET NOTIFICATIONS BY ROLE =================
const getAllNotifications = async (req, res) => {
  try {
    const { role } = req.query;

    let result;

    if (role && role !== 'admin') {
      result = await pool.query(
        `
        SELECT *
        FROM notifications
        WHERE audience = 'all'
           OR LOWER(audience) = LOWER($1)
        ORDER BY created_at DESC
        `,
        [role]
      );
    } else {
      result = await pool.query(
        `
        SELECT *
        FROM notifications
        ORDER BY created_at DESC
        `
      );
    }

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching notifications:', error.message);
    res.status(500).json({
      message: 'Server error while fetching notifications',
      error: error.message,
    });
  }
};

// ================= GET NOTIFICATION COUNT =================
const getNotificationCount = async (req, res) => {
  try {
    const { role } = req.query;

    let result;

    if (role && role !== 'admin') {
      result = await pool.query(
        `
        SELECT COUNT(*) AS count
        FROM notifications
        WHERE audience = 'all'
           OR LOWER(audience) = LOWER($1)
        `,
        [role]
      );
    } else {
      result = await pool.query(
        `
        SELECT COUNT(*) AS count
        FROM notifications
        `
      );
    }

    res.status(200).json({
      count: Number(result.rows[0].count),
    });
  } catch (error) {
    console.error('Error counting notifications:', error.message);
    res.status(500).json({
      message: 'Server error while counting notifications',
      error: error.message,
    });
  }
};

// ================= CREATE NOTIFICATION =================
const createNotification = async (req, res) => {
  try {
    const { title, message, admin_id, audience } = req.body;

    if (!title || !message || admin_id == null) {
      return res.status(400).json({
        message: 'title, message, and admin_id are required',
      });
    }

    if (title.trim() === '' || message.trim() === '') {
      return res.status(400).json({
        message: 'title and message cannot be empty',
      });
    }

    const allowedAudience = ['all', 'student', 'students', 'teacher', 'teachers'];
    const cleanAudience = (audience || 'all').toLowerCase();

    if (!allowedAudience.includes(cleanAudience)) {
      return res.status(400).json({
        message: 'Invalid audience. Use all, students, or teachers',
      });
    }

    const normalizedAudience =
      cleanAudience === 'student'
        ? 'students'
        : cleanAudience === 'teacher'
        ? 'teachers'
        : cleanAudience;

    const result = await pool.query(
      `
      INSERT INTO notifications (title, message, admin_id, audience)
      VALUES ($1, $2, $3, $4)
      RETURNING *;
      `,
      [title.trim(), message.trim(), admin_id, normalizedAudience]
    );

    res.status(201).json({
      message: 'Notification created successfully',
      notification: result.rows[0],
    });
  } catch (error) {
    console.error('Error creating notification:', error.message);
    res.status(500).json({
      message: 'Server error while creating notification',
      error: error.message,
    });
  }
};

// ================= DELETE NOTIFICATION =================
const deleteNotification = async (req, res) => {
  try {
    const { id } = req.params;

    const result = await pool.query(
      'DELETE FROM notifications WHERE id = $1 RETURNING *',
      [id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        message: 'Notification not found',
      });
    }

    res.status(200).json({
      message: 'Notification deleted successfully',
      deletedNotification: result.rows[0],
    });
  } catch (error) {
    console.error('Error deleting notification:', error.message);
    res.status(500).json({
      message: 'Server error while deleting notification',
      error: error.message,
    });
  }
};

module.exports = {
  getAllNotifications,
  getNotificationCount,
  createNotification,
  deleteNotification,
};