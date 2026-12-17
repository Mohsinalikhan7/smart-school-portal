const pool = require('../config/db');

const getAllSubjects = async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT id, subject_name
      FROM subjects
      WHERE is_active = true
      ORDER BY subject_name ASC
    `);

    res.status(200).json(result.rows);
  } catch (error) {
    console.error('Error fetching subjects:', error.message);
    res.status(500).json({
      message: 'Server error while fetching subjects',
      error: error.message,
    });
  }
};

module.exports = {
  getAllSubjects,
};