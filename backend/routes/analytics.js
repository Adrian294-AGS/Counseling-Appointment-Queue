const express = require("express");
const db = require("../config/db");
const { authenticate, authorize } = require("../middleware/auth");
const logger = require("../middleware/logger");

const router = express.Router();

router.get(
  "/summary",
  authenticate,
  authorize("intake_staff", "counselor", "admin"),
  async (req, res) => {
    try {
      // Total appointments
      const [totalResult] = await db.execute('SELECT COUNT(*) as total FROM appointments');
      const totalAppointments = totalResult[0].total;

      // Appointments by status
      const [statusResult] = await db.execute(`
        SELECT status, COUNT(*) as count 
        FROM appointments 
        GROUP BY status
      `);

      // Appointments by category
      const [categoryResult] = await db.execute(`
        SELECT reason_category, COUNT(*) as count 
        FROM appointments 
        GROUP BY reason_category
      `);

      // Recent activity (last 7 days)
      const [recentResult] = await db.execute(`
        SELECT DATE(created_at) as date, COUNT(*) as count 
        FROM appointments 
        WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)
        GROUP BY DATE(created_at)
        ORDER BY date ASC
      `);

      res.json({
        totalAppointments,
        byStatus: statusResult,
        byCategory: categoryResult,
        recentActivity: recentResult
      });
    } catch (err) {
      logger.error("Analytics fetch error", { error: err.message, correlation_id: req.correlationId });
      res.status(500).json({ 
        error: { code: 'SERVER_ERROR', message: 'Failed to fetch analytics', correlation_id: req.correlationId } 
      });
    }
  }
);

module.exports = router;