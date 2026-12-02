const { validationResult } = require('express-validator');

// G-09, G-16: Standardized validation error handler
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    const formattedErrors = {};
    for (const error of errors.array()) {
      if (!formattedErrors[error.path]) {
        formattedErrors[error.path] = [];
      }
      formattedErrors[error.path].push(error.msg);
    }
    
    return res.status(400).json({
      error: {
        code: 'VALIDATION_FAILED',
        message: 'The given data was invalid.',
        fields: formattedErrors,
        correlation_id: req.correlationId || 'unknown',
      }
    });
  }
  next();
};

module.exports = validate;