const app = require('./app');
require('dotenv').config();

const {
  autoGenerateMonthlyFees,
} = require('./services/autoFeeService');

const PORT = process.env.PORT || 5000;

// AUTO GENERATE FEES ON SERVER START
autoGenerateMonthlyFees();

app.listen(PORT, () => {
  console.log(`✅ Server running on port ${PORT}`);
});