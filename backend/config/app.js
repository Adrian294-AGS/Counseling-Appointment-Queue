require('dotenv').config();

const isDev = process.env.NODE_ENV !== 'production';
const jwtSecret = process.env.JWT_SECRET;

// G-10: Refuse to start without a strong secret (32+ chars)
if (!jwtSecret || jwtSecret.length < 32) {
  console.error('FATAL: JWT_SECRET must be set and at least 32 characters long.');
  process.exit(1);
}

module.exports = {
  port: process.env.PORT || 3000,
  nodeEnv: process.env.NODE_ENV || 'development',
  jwtSecret,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '2h', // G-11: Reduced to 2h
  corsOrigin: isDev ? true : (process.env.CORS_ORIGIN || 'https://yourdomain.com'),
};