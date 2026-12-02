const express = require("express");
const { body, param } = require("express-validator");
const db = require("../config/db");
const AppointmentModel = require("../models/appointment");
const { authenticate, authorize } = require("../middleware/auth");
const validate = require("../middleware/validate");
const logger = require("../middleware/logger");

const router = express.Router();

// G-06: Student identity comes from the verified token, NEVER from the body
router.post(
  "/",
  authenticate,
  authorize("student"),
  [
    body("studentId").optional().matches(/^S-\d{5}$/).withMessage("Invalid student ID"),
    body("reasonCategory").isIn(["Academic", "Personal", "Career"]).withMessage("Invalid category"),
    body("requestedTime").isISO8601().withMessage("Invalid requested time"),
  ],
  validate,
  async (req, res) => {
    const { reasonCategory, requestedTime } = req.body;

    try {
      const appointmentId = await AppointmentModel.create({
        studentId: req.user.student_id, // G-06: Identity from token
        reasonCategory,
        requestedTime,
      });

      await AppointmentModel.recordAudit({
        userId: req.user.id,
        action: "CREATE",
        resourceType: "appointment",
        resourceId: appointmentId,
        details: { reasonCategory },
      });

      logger.info("Appointment request processed", {
        appointmentId,
        userId: req.user.id,
        role: req.user.role,
      });

      const appointment = await AppointmentModel.findById(appointmentId);
      res.status(201).json(appointment);
    } catch (err) {
      logger.error("Create appointment error", { error: err.message });
      res.status(500).json({ 
        error: { code: 'SERVER_ERROR', message: 'Failed to create appointment', correlation_id: req.correlationId } 
      });
    }
  },
);

router.get("/", authenticate, async (req, res) => {
  try {
    let appointments;

    if (req.user.role === "student") {
      appointments = await AppointmentModel.findByStudentId(req.user.student_id);
    } else {
      appointments = await AppointmentModel.findAll({
        status: req.query.status,
        limit: parseInt(req.query.limit) || 50,
        offset: parseInt(req.query.offset) || 0,
      });
    }

    res.json(appointments);
  } catch (err) {
    logger.error("List appointments error", { error: err.message });
    res.status(500).json({ error: "Failed to fetch appointments" });
  }
});

router.get(
  "/manual-review",
  authenticate,
  authorize("intake_staff", "counselor"),
  async (req, res) => {
    try {
      const appointments = await AppointmentModel.findAll({
        status: "permanent_failure_manual_review",
      });
      res.json(appointments);
    } catch (err) {
      logger.error("Manual review fetch error", { error: err.message });
      res.status(500).json({ error: "Failed to fetch manual review queue" });
    }
  },
);

// Counselor: Get their assigned appointments
router.get(
  "/my-assignments",
  authenticate,
  authorize("counselor"),
  async (req, res) => {
    try {
      const [rows] = await db.execute(
        'SELECT * FROM appointments WHERE counselor_id = ? ORDER BY requested_time DESC',
        [req.user.id]
      );
      res.json(rows);
    } catch (err) {
      logger.error("My assignments fetch error", { error: err.message });
      res.status(500).json({ error: "Failed to fetch your assignments" });
    }
  }
);

// Resolve an appointment (Counselor only)
router.post(
  "/:id/resolve",
  authenticate,
  authorize("counselor"),
  [param("id").isInt(), body("notes").optional().isString()],
  validate,
  async (req, res) => {
    try {
      const appointment = await AppointmentModel.findById(req.params.id);
      if (!appointment) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } });
      }

      // Counselors can only resolve their own assignments
      if (appointment.counselor_id !== req.user.id) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } });
      }

      const updated = await AppointmentModel.transitionState(
        req.params.id,
        "resolved",
        req.user.id,
        { notes: req.body.notes || null }
      );

      logger.info("Appointment resolved", { appointmentId: req.params.id, userId: req.user.id });
      res.json(updated);
    } catch (err) {
      if (err.message.includes("Invalid state transition")) {
        return res.status(400).json({ error: { code: 'VALIDATION_FAILED', message: err.message, correlation_id: req.correlationId } });
      }
      logger.error("Resolve appointment error", { error: err.message });
      res.status(500).json({ error: { code: 'SERVER_ERROR', message: 'Failed to resolve appointment', correlation_id: req.correlationId } });
    }
  }
);

// G-08: Return 404 instead of 403 for IDOR (prevents enumeration)
router.get("/:id", authenticate, [param("id").isInt()], validate, async (req, res) => {
  try {
    const appointment = await AppointmentModel.findById(req.params.id);

    if (!appointment) {
      return res.status(404).json({ 
        error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } 
      });
    }

    // G-08: Students can only see their own appointments
    if (
      req.user.role === "student" &&
      appointment.student_id !== req.user.student_id
    ) {
      return res.status(404).json({ 
        error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } 
      });
    }

    res.json(appointment);
  } catch (err) {
    logger.error("Get appointment error", { error: err.message });
    res.status(500).json({ 
      error: { code: 'SERVER_ERROR', message: 'Failed to fetch appointment', correlation_id: req.correlationId } 
    });
  }
});

// ==========================================
// Phase 2: State Machine Transitions
// ==========================================

// Assign a counselor and confirm the appointment (Intake Staff only)
router.post(
  "/:id/assign",
  authenticate,
  authorize("intake_staff"),
  [param("id").isInt(), body("counselorId").isInt().withMessage("Valid counselorId required")],
  validate,
  async (req, res) => {
    try {
      const appointment = await AppointmentModel.transitionState(
        req.params.id,
        "confirmed",
        req.user.id,
        { counselor_id: req.body.counselorId }
      );
      
      await AppointmentModel.recordAudit({
        userId: req.user.id,
        action: "ASSIGN_COUNSELOR",
        resourceType: "appointment",
        resourceId: parseInt(req.params.id),
        details: { counselorId: req.body.counselorId },
      });

      logger.info("Appointment assigned", { appointmentId: req.params.id, userId: req.user.id });
      res.json(appointment);
    } catch (err) {
      if (err.message.includes("Invalid state transition") || err.message.includes("not found")) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: err.message, correlation_id: req.correlationId } });
      }
      logger.error("Assign appointment error", { error: err.message });
      res.status(500).json({ error: { code: 'SERVER_ERROR', message: 'Failed to assign appointment', correlation_id: req.correlationId } });
    }
  }
);

// Reschedule an appointment (Intake Staff or Counselor)
router.post(
  "/:id/reschedule",
  authenticate,
  authorize("intake_staff", "counselor"),
  [param("id").isInt(), body("requestedTime").isISO8601().withMessage("Valid requestedTime required")],
  validate,
  async (req, res) => {
    try {
      const appointment = await AppointmentModel.transitionState(
        req.params.id,
        "rescheduled",
        req.user.id,
        { requested_time: req.body.requestedTime }
      );

      logger.info("Appointment rescheduled", { appointmentId: req.params.id, userId: req.user.id });
      res.json(appointment);
    } catch (err) {
      if (err.message.includes("Invalid state transition") || err.message.includes("not found")) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: err.message, correlation_id: req.correlationId } });
      }
      logger.error("Reschedule appointment error", { error: err.message });
      res.status(500).json({ error: { code: 'SERVER_ERROR', message: 'Failed to reschedule appointment', correlation_id: req.correlationId } });
    }
  }
);

// Cancel an appointment (Student, Intake Staff, or Counselor)
router.post(
  "/:id/cancel",
  authenticate,
  authorize("student", "intake_staff", "counselor"),
  [param("id").isInt()],
  validate,
  async (req, res) => {
    try {
      const appointment = await AppointmentModel.findById(req.params.id);
      if (!appointment) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } });
      }

      // G-08: Students can only cancel their own appointments
      if (req.user.role === "student" && appointment.student_id !== req.user.student_id) {
        return res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Appointment not found', correlation_id: req.correlationId } });
      }

      const updated = await AppointmentModel.transitionState(
        req.params.id,
        "cancelled",
        req.user.id
      );

      logger.info("Appointment cancelled", { appointmentId: req.params.id, userId: req.user.id });
      res.json(updated);
    } catch (err) {
      if (err.message.includes("Invalid state transition")) {
        return res.status(400).json({ error: { code: 'VALIDATION_FAILED', message: err.message, correlation_id: req.correlationId } });
      }
      logger.error("Cancel appointment error", { error: err.message });
      res.status(500).json({ error: { code: 'SERVER_ERROR', message: 'Failed to cancel appointment', correlation_id: req.correlationId } });
    }
  }
);

// Update appointment status (Intake Staff or Counselor)
router.patch(
  "/:id",
  authenticate,
  authorize("intake_staff", "counselor"),
  [
    param("id").isInt(),
    body("status").isIn([
      "pending",
      "confirmed",
      "rescheduled",
      "cancelled",
      "resolved",
      "transient_failure",
      "permanent_failure_manual_review",
    ]).withMessage("Invalid status"),
  ],
  validate,
  async (req, res) => {
    try {
      const appointment = await AppointmentModel.transitionState(
        req.params.id,
        req.body.status,
        req.user.id
      );
      res.json(appointment);
    } catch (err) {
      if (err.message.includes("Appointment not found")) {
        return res.status(404).json({
          error: {
            code: "NOT_FOUND",
            message: "Appointment not found",
            correlation_id: req.correlationId,
          },
        });
      }
      if (err.message.includes("Invalid state transition")) {
        return res.status(400).json({
          error: {
            code: "VALIDATION_FAILED",
            message: err.message,
            correlation_id: req.correlationId,
          },
        });
      }
      logger.error("Update appointment status error", { error: err.message });
      res.status(500).json({
        error: {
          code: "SERVER_ERROR",
          message: "Failed to update appointment",
          correlation_id: req.correlationId,
        },
      });
    }
  }
);

module.exports = router;
