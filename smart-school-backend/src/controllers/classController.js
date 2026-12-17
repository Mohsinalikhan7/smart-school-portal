const pool = require('../config/db');

const getAllClasses = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT id, class_name
      FROM classes
      WHERE is_active = true
      ORDER BY grade ASC, section ASC
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching classes:', error.message);
    res.status(500).json({
      message: 'Server error while fetching classes',
      error: error.message,
    });
  }
};

module.exports = {
  getAllClasses,
};