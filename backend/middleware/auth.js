const jwt = require('jsonwebtoken');
const config = require('../config/app');
const logger = require('./logger');
const UserModel = require('../models/user');

const authenticate = async (req, res, next) => {
  const authHeader = req.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    logger.warn('Authentication failed: Missing or invalid authorization header', {
      ip: req.ip,
      path: req.path,
    });
    return res.status(401).json({ 
      error: { code: 'UNAUTHENTICATED', message: 'Authentication required', correlation_id: req.correlationId } 
    });
  }

  const token = authHeader.substring(7);

  try {
    const decoded = jwt.verify(token, config.jwtSecret);
    
    // G-11: Check if user is active and token version matches
    const user = await UserModel.findById(decoded.id);
    if (!user) {
      return res.status(401).json({ 
        error: { code: 'UNAUTHENTICATED', message: 'User not found', correlation_id: req.correlationId } 
      });
    }
    
    if (!user.is_active) {
      return res.status(401).json({ 
        error: { code: 'UNAUTHENTICATED', message: 'Account is deactivated', correlation_id: req.correlationId } 
      });
    }

    if (user.token_version !== decoded.token_version) {
      return res.status(401).json({ 
        error: { code: 'TOKEN_EXPIRED', message: 'Token has been invalidated', correlation_id: req.correlationId } 
      });
    }

    req.user = { ...decoded, ...user };
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ 
        error: { code: 'TOKEN_EXPIRED', message: 'Token has expired', correlation_id: req.correlationId } 
      });
    }
    logger.warn('Authentication failed: Invalid token', {
      ip: req.ip,
      path: req.path,
      error: err.message,
    });
    return res.status(401).json({ 
      error: { code: 'UNAUTHENTICATED', message: 'Invalid token', correlation_id: req.correlationId } 
    });
  }
};

const authorize = (...roles) => {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      logger.warn('Authorization failed: Insufficient role', {
        userId: req.user?.id,
        requiredRoles: roles,
        userRole: req.user?.role,
      });
      return res.status(403).json({ 
        error: { code: 'FORBIDDEN', message: 'Insufficient permissions', correlation_id: req.correlationId } 
      });
    }
    next();
  };
};

module.exports = { authenticate, authorize };