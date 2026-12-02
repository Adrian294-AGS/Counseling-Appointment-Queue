const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const { randomUUID } = require('crypto');
const config = require('./config/app');
const logger = require('./middleware/logger');
const authRoutes = require('./routes/auth');
const appointmentRoutes = require('./routes/appointments');
const analyticsRoutes = require('./routes/analytics');
const auditRoutes = require('./routes/audit');
const adminRoutes = require('./routes/admin');

const app = express();

// Disable ETag generation to prevent 304 Not Modified responses with empty bodies
app.disable('etag');

app.use(helmet());
app.use(cors({ origin: config.corsOrigin, credentials: true }));
app.use(express.json({ limit: '10kb' }));

// Request context middleware for correlation ID
app.use((req, res, next) => {
  req.correlationId = req.headers['x-correlation-id'] || randomUUID();
  res.setHeader('X-Correlation-Id', req.correlationId);
  next();
});

// Custom morgan token for correlation ID
morgan.token('correlation-id', (req) => req.correlationId);

app.use(morgan(':method :url :status :res[content-length] - :response-time ms [CID: :correlation-id]', {
  stream: { write: (msg) => logger.info(msg.trim(), { source: 'http' }) },
}));

// Disable caching for all API routes to prevent 304 Not Modified responses
app.use('/api', (req, res, next) => {
  res.set('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.set('Pragma', 'no-cache');
  res.set('Expires', '0');
  next();
});

app.use('/api/auth', authRoutes);
app.use('/api/appointments', appointmentRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/audit', auditRoutes);
app.use('/api/admin', adminRoutes);

app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Standard error handler
app.use((err, req, res, next) => {
  logger.error('Unhandled error', { error: err.message, stack: err.stack, correlation_id: req.correlationId });
  res.status(500).json({ 
    error: { 
      code: 'SERVER_ERROR', 
      message: 'An unexpected error occurred.', 
      correlation_id: req.correlationId 
    } 
  });
});

if (require.main === module) {
  app.listen(config.port, () => {
    logger.info(`Server running on port ${config.port}`, { env: config.nodeEnv });
  });
}

module.exports = app;