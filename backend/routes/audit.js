const express = require("express");
const db = require("../config/db");
const { authenticate, authorize } = require("../middleware/auth");
const logger = require("../middleware/logger");

const router = express.Router();

router.get(
  "/",
  authenticate,
  authorize("intake_staff", "counselor", "admin"),
  async (req, res) => {
    try {
      // Fetch the last 100 audit logs, joining with users table to get the username
      const [rows] = await db.execute(`
        SELECT 
          a.id, 
          a.user_id, 
          u.username, 
          a.action, 
          a.resource_type, 
          a.resource_id, 
          a.details, 
          a.created_at 
        FROM audit_logs a
        LEFT JOIN users u ON a.user_id = u.id
        ORDER BY a.created_at DESC
        LIMIT 100
      `);

      // Parse the JSON details field for each row
      const logs = rows.map(row => ({
        ...row,
        details: typeof row.details === 'string' ? JSON.parse(row.details) : row.details
      }));

      res.json(logs);
    } catch (err) {
      logger.error("Audit log fetch error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({ 
        error: { code: 'SERVER_ERROR', message: 'Failed to fetch audit logs', correlation_id: req.correlationId } 
      });
    }
  }
);

module.exports = router;