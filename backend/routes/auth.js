const express = require("express");
const jwt = require("jsonwebtoken");
const { body } = require("express-validator");
const rateLimit = require("express-rate-limit");
const UserModel = require("../models/user");
const { hashPassword, verifyPassword } = require("../utils/crypto");
const { authenticate, authorize } = require("../middleware/auth");
const validate = require("../middleware/validate");
const logger = require("../middleware/logger");
const config = require("../config/app");

const router = express.Router();
const COUNSELING_FIELDS = ["Academic", "Personal", "Career"];

const usernameValidation = body("username")
  .trim()
  .isLength({ min: 3, max: 50 })
  .withMessage("Username must be between 3 and 50 characters");
const passwordValidation = body("password")
  .isLength({ min: 8, max: 72 })
  .withMessage("Password must be between 8 and 72 characters");

function isDuplicateUserError(err) {
  return err.code === "ER_DUP_ENTRY";
}

router.post(
  "/register",
  [
    usernameValidation,
    passwordValidation,
    body("studentId").trim().matches(/^S-\d{5}$/).withMessage("Invalid student ID"),
  ],
  validate,
  async (req, res) => {
    try {
      const userId = await UserModel.create({
        username: req.body.username,
        passwordHash: await hashPassword(req.body.password),
        role: "student",
        studentId: req.body.studentId,
      });

      res.status(201).json({
        id: userId,
        username: req.body.username,
        role: "student",
        studentId: req.body.studentId,
      });
    } catch (err) {
      if (isDuplicateUserError(err)) {
        return res.status(409).json({
          error: { code: "CONFLICT", message: "Username or student ID is already registered.", correlation_id: req.correlationId },
        });
      }
      logger.error("Registration error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({
        error: { code: "SERVER_ERROR", message: "Failed to create account.", correlation_id: req.correlationId },
      });
    }
  },
);

router.post(
  "/accounts/staff",
  authenticate,
  authorize("counselor", "admin"),
  [usernameValidation, passwordValidation],
  validate,
  async (req, res) => {
    try {
      const userId = await UserModel.create({
        username: req.body.username,
        passwordHash: await hashPassword(req.body.password),
        role: "intake_staff",
      });
      res.status(201).json({ id: userId, username: req.body.username, role: "intake_staff" });
    } catch (err) {
      if (isDuplicateUserError(err)) {
        return res.status(409).json({
          error: { code: "CONFLICT", message: "Username is already in use.", correlation_id: req.correlationId },
        });
      }
      logger.error("Staff account creation error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({
        error: { code: "SERVER_ERROR", message: "Failed to create staff account.", correlation_id: req.correlationId },
      });
    }
  },
);

router.post(
  "/accounts/counselors",
  authenticate,
  authorize("admin"),
  [
    usernameValidation,
    passwordValidation,
    body("counselingField")
      .isIn(COUNSELING_FIELDS)
      .withMessage("Select a valid counseling field"),
  ],
  validate,
  async (req, res) => {
    try {
      const userId = await UserModel.create({
        username: req.body.username,
        passwordHash: await hashPassword(req.body.password),
        role: "counselor",
        counselingField: req.body.counselingField,
      });
      res.status(201).json({
        id: userId,
        username: req.body.username,
        role: "counselor",
        counselingField: req.body.counselingField,
      });
    } catch (err) {
      if (isDuplicateUserError(err)) {
        return res.status(409).json({
          error: { code: "CONFLICT", message: "Username is already in use.", correlation_id: req.correlationId },
        });
      }
      logger.error("Counselor account creation error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({
        error: { code: "SERVER_ERROR", message: "Failed to create counselor account.", correlation_id: req.correlationId },
      });
    }
  },
);

// G-11: Rate limiting for login (5 attempts per 15 minutes per IP)
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 5,
  standardHeaders: true,
  legacyHeaders: false,
  handler: (req, res) => {
    res.status(429).json({
      error: { code: 'RATE_LIMITED', message: 'Too many login attempts, please try again later.', correlation_id: req.correlationId }
    });
  }
});

router.post(
  "/login",
  loginLimiter,
  [
    body("username").trim().isLength({ min: 3, max: 50 }).withMessage("Invalid username"),
    body("password").isLength({ min: 6 }).withMessage("Invalid password"),
  ],
  validate,
  async (req, res) => {
    const { username, password } = req.body;

    try {
      const user = await UserModel.findByUsername(username);

      if (!user) {
        logger.warn("Login failed: User not found", { username, correlation_id: req.correlationId });
        return res.status(401).json({ 
          error: { code: 'UNAUTHENTICATED', message: 'Invalid credentials', correlation_id: req.correlationId } 
        });
      }

      // G-11: Check if account is locked
      if (user.locked_until && new Date(user.locked_until) > new Date()) {
        logger.warn("Login failed: Account locked", { userId: user.id, correlation_id: req.correlationId });
        return res.status(423).json({ 
          error: { code: 'ACCOUNT_LOCKED', message: 'Account is temporarily locked due to too many failed attempts.', correlation_id: req.correlationId } 
        });
      }

      const valid = await verifyPassword(password, user.password_hash);
      if (!valid) {
        // G-11: Increment failed login count and lock if necessary
        const newFailedCount = (user.failed_login_count || 0) + 1;
        let lockedUntil = null;
        
        if (newFailedCount >= 5) {
          lockedUntil = new Date(Date.now() + 15 * 60 * 1000); // 15 minutes
        }
        
        await UserModel.updateLoginState(user.id, { failedLoginCount: newFailedCount, lockedUntil });
        
        logger.warn("Login failed: Invalid password", { userId: user.id, failedCount: newFailedCount, correlation_id: req.correlationId });
        return res.status(401).json({ 
          error: { code: 'UNAUTHENTICATED', message: 'Invalid credentials', correlation_id: req.correlationId } 
        });
      }

      // Reset failed login count on success
      if (user.failed_login_count > 0) {
        await UserModel.updateLoginState(user.id, { failedLoginCount: 0, lockedUntil: null });
      }

      // G-11: Include token_version and student_id in JWT
      const token = jwt.sign(
        { id: user.id, username: user.username, role: user.role, student_id: user.student_id, token_version: user.token_version || 1 },
        config.jwtSecret,
        { expiresIn: config.jwtExpiresIn },
      );

      logger.info("User logged in", { userId: user.id, role: user.role, correlation_id: req.correlationId });

      res.json({
        token,
        user: {
          id: user.id,
          username: user.username,
          role: user.role,
          studentId: user.student_id,
          counselingField: user.counseling_field,
        },
      });
    } catch (err) {
      logger.error("Login error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({ 
        error: { code: 'SERVER_ERROR', message: 'Internal server error', correlation_id: req.correlationId } 
      });
    }
  },
);

router.get("/me", authenticate, async (req, res) => {
  try {
    const user = await UserModel.findById(req.user.id);
    if (!user) {
      return res.status(404).json({ 
        error: { code: 'NOT_FOUND', message: 'User not found', correlation_id: req.correlationId } 
      });
    }
    res.json({
      id: user.id,
      username: user.username,
      role: user.role,
      studentId: user.student_id,
      counselingField: user.counseling_field,
    });
  } catch (err) {
    logger.error("Get me error", { error: err.message, correlation_id: req.correlationId });
    res.status(500).json({ 
      error: { code: 'SERVER_ERROR', message: 'Internal server error', correlation_id: req.correlationId } 
    });
  }
});

module.exports = router;
