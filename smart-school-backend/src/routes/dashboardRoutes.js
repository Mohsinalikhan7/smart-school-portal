const express = require('express');
const router = express.Router();

const {
  getAdminAnalytics,
} = require('../controllers/dashboardController');

router.get('/analytics', getAdminAnalytics);

module.exports = router;