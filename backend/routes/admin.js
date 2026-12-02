const express = require("express");
const db = require("../config/db");
const { authenticate, authorize } = require("../middleware/auth");
const logger = require("../middleware/logger");

const router = express.Router();

router.get(
  "/overview",
  authenticate,
  authorize("admin"),
  async (req, res) => {
    try {
      const [appointmentTotals] = await db.execute(
        "SELECT COUNT(*) AS total FROM appointments",
      );
      const [appointmentsByStatus] = await db.execute(`
        SELECT status, COUNT(*) AS count
        FROM appointments
        GROUP BY status
      `);
      const [appointmentsByCategory] = await db.execute(`
        SELECT reason_category, COUNT(*) AS count
        FROM appointments
        GROUP BY reason_category
      `);
      const [appointmentsByDay] = await db.execute(`
        SELECT DATE(created_at) AS date, COUNT(*) AS count
        FROM appointments
        WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
        GROUP BY DATE(created_at)
        ORDER BY date ASC
      `);
      const [userTotals] = await db.execute(`
        SELECT role, is_active, COUNT(*) AS count
        FROM users
        GROUP BY role, is_active
      `);
      const [teamMembers] = await db.execute(`
        SELECT
          u.id,
          u.username,
          u.role,
          u.counseling_field,
          u.is_active,
          COUNT(a.id) AS active_assignments
        FROM users u
        LEFT JOIN appointments a
          ON a.counselor_id = u.id
          AND a.status IN ('pending', 'confirmed', 'rescheduled')
        WHERE u.role IN ('counselor', 'intake_staff')
        GROUP BY u.id, u.username, u.role, u.counseling_field, u.is_active
        ORDER BY u.role, u.username
      `);
      const [recentAppointments] = await db.execute(`
        SELECT
          a.id,
          a.reason_category,
          a.requested_time,
          a.status,
          a.created_at,
          u.username AS counselor_username
        FROM appointments a
        LEFT JOIN users u ON a.counselor_id = u.id
        ORDER BY a.created_at DESC
        LIMIT 8
      `);
      const [recentActivity] = await db.execute(`
        SELECT
          a.id,
          a.action,
          a.resource_type,
          a.created_at,
          u.username
        FROM audit_logs a
        LEFT JOIN users u ON a.user_id = u.id
        ORDER BY a.created_at DESC
        LIMIT 8
      `);

      const countStatuses = appointmentsByStatus.map((row) => ({
        ...row,
        count: Number(row.count),
      }));
      const countCategories = appointmentsByCategory.map((row) => ({
        ...row,
        count: Number(row.count),
      }));
      const countDays = appointmentsByDay.map((row) => ({
        ...row,
        count: Number(row.count),
      }));
      const countUsers = userTotals.map((row) => ({
        ...row,
        count: Number(row.count),
        is_active: row.is_active === true || Number(row.is_active) === 1,
      }));
      const countTeamAssignments = teamMembers.map((row) => ({
        ...row,
        is_active: row.is_active === true || Number(row.is_active) === 1,
        active_assignments: Number(row.active_assignments),
      }));
      const statusCount = (status) =>
        Number(
          appointmentsByStatus.find((row) => row.status === status)?.count ??
            0,
        );

      res.json({
        appointments: {
          total: Number(appointmentTotals[0].total),
          needingReview:
            statusCount("transient_failure") +
            statusCount("permanent_failure_manual_review"),
          byStatus: countStatuses,
          byCategory: countCategories,
          recentActivity: countDays,
        },
        users: countUsers,
        team: countTeamAssignments,
        recentAppointments,
        recentAudit: recentActivity,
      });
    } catch (err) {
      logger.error("Admin overview fetch error", {
        error: err.message,
        correlation_id: req.correlationId,
      });
      res.status(500).json({
        error: {
          code: "SERVER_ERROR",
          message: "Failed to fetch admin overview",
          correlation_id: req.correlationId,
        },
      });
    }
  },
);

module.exports = router;
