# Project 4: Counseling Appointment Queue
### Master Build Guide for the AI Coding Agent (Node.js/Express API + Flutter Web)

Course: PFEBSIT 002 Integrative Programming and Technologies 2
School: University of La Salette, Inc., College of Information Technology
Period: Weeks 13 to 18 (SA7, SA8, IA5, IA6, Week 16 evaluation, SA9, AS3, E3)

This guide is written for the project as it exists TODAY in the workspace. Section 3 lists what was verified in the real files and what is wrong or missing. Everything after Section 3 is the target the AI must build.

---

## 0. HOW THE AI AGENT MUST USE THIS FILE

1. This file is the single source of truth. If an earlier conversation, existing code, or your own preference conflicts with it, this file wins.
2. Work in the phases of Section 19, in order. Finish a phase, run its acceptance checks, then continue. Never start phase N+1 with phase N broken.
3. Do not invent features outside Section 2. Optional features must never delay the required workflow.
4. Never use real personal data, real credentials, or production secrets. Only the fictional seed data in Section 17.
5. Counseling content (the student's concern note, anything describing why they want counseling) must NEVER appear in logs, notifications, error messages, URLs, audit metadata, or staff-facing responses. This is the most important rule.
6. All business rules and authorization are enforced on the SERVER. Hiding a button in Flutter is never a security control.
7. Every state change writes an audit log row.
8. Before editing any existing file, read it first. Never patch from memory. Prefer small surgical edits over rewriting whole files, except when a file is being replaced on purpose (this guide says so explicitly).
9. If something is ambiguous, pick the simplest option that satisfies this guide, state the assumption in one line, and continue.
10. Code must be readable and commented where logic is non-obvious, because the student must defend it in a viva (E3).

### 0.1 Brud Code working rules for this project
- All paths are relative to the workspace root (the folder "Counseling Appointment Queue"). No absolute paths, no leading "./".
- The developer machine is Windows. Terminal commands must work in PowerShell/cmd. Do not rely on bash-only syntax. The existing backend/scripts/deploy.sh and rollback.sh are bash; run them only via Git Bash, WSL, or inside Docker, and say so.
- Flutter code lives at the workspace root (lib/, pubspec.yaml, web/). Backend code lives in backend/. Documentation lives in docs/.
- Batch independent reads and patches into one Brud block. Keep each read batch within the block's read budget.
- After each phase, report: what changed, how to run it, how to test it, and which evidence to capture (screenshot, log excerpt, test output).

---

## 1. PROJECT SUMMARY

A counseling office receives appointment requests from students. The system organizes them in a queue, matches them to counselor availability, confirms appointments, supports rescheduling and cancellation, and records attendance, while protecting sensitive information at every step.

Users:
- Student: submits and manages their own request.
- Intake Staff: manages the queue, matches, confirms, handles escalations and manual-review items. Never sees counseling content.
- Counselor: manages own availability, confirms assignments, records attendance. Sees the concern note only for requests assigned to them.
- Admin: manages accounts, views audit logs and system health. Never sees counseling content.

Core value: an orderly queue, safe automation, and privacy by design.

---

## 2. SCOPE BOUNDARY

### 2.1 In scope (required)
- Request intake, queue management, availability matching, confirmation, rescheduling, cancellation, attendance status
- Reminder scheduling and sending through a SIMULATED notification gateway
- Queue update automation, escalation, bounded retries, recovery, manual-review state
- Authentication, role-based authorization, audit logging
- Flutter Web screens for all roles, responsive, with all required UI states
- Tests, OpenAPI docs, deployment evaluation, UAT, documentation

### 2.2 Out of scope (do NOT build)
- Real email/SMS providers or any production integration
- Chat, video, payments, file uploads, clinical records, session notes, diagnoses
- Native mobile apps (Flutter Web only), SSO, social login, multi-language
- Any AI feature inside the product

### 2.3 Optional (only after everything required is done and tested)
- Specialization filter, anonymized CSV statistics, dark mode

---

## 3. CURRENT STATE AUDIT (verified from the real files)

### 3.1 What exists and is reusable
- backend/server.js: Express with helmet, cors (configured origin), json body limit 10kb, morgan to logger, /health, central error handler, exports app for tests.
- backend/routes/auth.js: POST /login (bcrypt verify, JWT), GET /me.
- backend/routes/appointments.js: create, list, manual-review list, get by id, patch.
- backend/middleware/auth.js: authenticate (Bearer JWT) and authorize(...roles).
- backend/middleware/logger.js: JSON structured logger, console plus file in production.
- backend/models/appointment.js and user.js: parameterized SQL via mysql2.
- backend/utils/crypto.js: bcrypt hash/verify, 10 salt rounds.
- backend/docs/schema.sql: users, appointments, audit_logs tables.
- backend/scripts: seed.js, load-test.js, deploy.sh, rollback.sh; backend/monitoring/health-check.js; Dockerfile and docker-compose.yml; Jest plus supertest tests (auth, appointments, performance).
- Flutter: lib/api/api_client.dart (real HTTP calls to /api/auth/login and /api/appointments), models/appointment.dart, queue_status_screen.dart, request_appointment_screen.dart, indigo Material theme.
- Docs: docs/week13_sa7_evidence.md and docs/week14_sa8_ia5_evidence.md.

### 3.2 Gaps and defects to fix (IDs are referenced by the phases)

Connection and structure
- G-01: Flutter is NOT connected to the backend. lib/auth/auth_service.dart is a mock (hardcoded student1/password123, fake token) and never calls ApiClient.login. lib/counseling_queue/services/appointment_service.dart is an in-memory simulation and never calls the API. ApiClient is unused. The Week 13 and Week 14 evidence docs describe this mock, not the real system.
- G-02: lib/main.dart opens directly on RequestAppointmentScreen. There is no login screen, no role-based routing, no session handling. The default Flutter counter template (MyHomePage) is still in the file.
- G-03: lib/file_converter_page.dart is leftover template code unrelated to this project. Remove it.
- G-04: lib/config/app_config.dart contains mockJwtSecret. A JWT secret must NEVER be in a client app (a Flutter Web build is public). Remove it. The client only needs API_BASE_URL.
- G-05: Frontend state is static singletons (AuthService, AppointmentService) with setState. Replace with the architecture in Section 15.

Authorization and security (backend)
- G-06: POST /api/appointments trusts studentId from the request body. A student can create requests for another student. The student identity must come from the verified token, never from the body.
- G-07: PATCH /api/appointments/:id has no role restriction and no state machine. A student can set status to "confirmed" on their own request, and any staff role can set any status. All status changes must go through the state machine (Section 7) with per-action permissions.
- G-08: GET and PATCH on another student's appointment return 403, which reveals the record exists. Return 404 instead.
- G-09: GET /:id declares param("id").isInt() but never calls validationResult, so the validator does nothing. PATCH validates but GET does not. Every route with validators must check the result.
- G-10: JWT_SECRET can be undefined if the env var is missing; the server would still start. The server must refuse to start without a strong secret (32+ chars).
- G-11: JWT lifetime defaults to 24h, there is no logout/revocation, and deactivated users are not checked per request. No rate limiting and no login lockout exist.
- G-12: Login failure logs include the username. Failed attempts must be audited by user id when known and never log the attempted password; do not log usernames of unknown accounts in plain form.
- G-13: logger.js spreads any context object into the log line with no redaction. Add a redaction layer (Section 14.3) so note text, tokens, passwords, and emails can never be logged.
- G-14: appointments.student_id is a free VARCHAR (S-12345) with no foreign key. Staff screens and responses expose the raw student id. Use a user foreign key and a pseudonymous display code.
- G-15: updateStatus increments retry_count on every call, which mixes status changes with retries. Retries belong to the notification outbox (Section 10), not the appointment row.
- G-16: Error responses are inconsistent ({error: "..."} and {errors: [...]}). Standardize (Section 11.1).

Missing features versus the assignment
- G-17: No counselor availability, no slots table, no availability matching.
- G-18: No admin role (schema enum has only student, counselor, intake_staff).
- G-19: No attendance recording, no reschedule or cancellation rules, no queue position.
- G-20: No automation on the backend at all: no scheduler, no reminders, no notification outbox, no retry/backoff, no escalation, no manual-review items table. The only retry demo is a fake one inside the Flutter service.
- G-21: No optional concern note field, no encryption of it.
- G-22: Flutter has no screens for counselor, intake staff, or admin; no loading/network/server-error/forbidden states; queue_status_screen shows raw lastError text to the user (internal error leak) and raw student id.
- G-23: seed.js gives every account the same password (password123). Acceptable only as a clearly documented dev-only seed, and it must also create the new roles and demo data (Section 17).
- G-24: Tests cover only auth and a few appointment cases against a live database. No authorization matrix, no IDOR, no state-machine, no automation, no log-leak tests, no Flutter tests beyond the default widget_test.
- G-25: No OpenAPI document, no ADRs, no traceability file, no residual-risk register, no UAT report.

### 3.3 Verified good practices to keep
Parameterized SQL everywhere, helmet, CORS to a configured origin, body size limit, bcrypt, audit_logs table, role middleware, health endpoint, Docker files, structured JSON logger.

---

## 4. TARGET STACK AND LAYOUT

Backend (keep what exists, add what is needed):
- Node.js 18+, Express 4, mysql2, jsonwebtoken, bcrypt, express-validator, helmet, cors, morgan, dotenv (already installed)
- ADD: express-rate-limit (rate limiting), node-cron (worker scheduling), uuid (correlation ids), yaml-based OpenAPI file written by hand (docs/openapi.yaml)
- Tests: Jest plus supertest (already installed). Use a separate test database configured through env (DB_NAME_TEST); never run tests against demo data.
- MySQL 8 (needed for SELECT ... FOR UPDATE SKIP LOCKED).

Frontend (keep what exists, add what is needed):
- Flutter stable, target web only. Keep the http package already used by ApiClient.
- ADD: flutter_riverpod (state), go_router (routing and role guards), intl (dates, Asia/Manila).
- Tests: flutter_test plus mocktail.

Target backend layout (new items marked NEW):

    backend/
      server.js                  (existing; add rate limit, request id, v-routes)
      worker.js                  NEW  separate process: scheduler and jobs
      config/app.js, db.js       (existing; app.js must validate required env)
      db/migrations/             NEW  numbered .sql files, applied by scripts/migrate.js
      middleware/
        auth.js                  (existing; extend: active-user check, token_version)
        logger.js                (existing; add redaction)
        requestContext.js        NEW  correlation id per request
        errorHandler.js          NEW  standard error format
        rateLimits.js            NEW
        validate.js              NEW  runs validationResult and returns 422/400 in standard format
      models/                    (existing; extend: slot.js, outbox.js, manualReview.js, audit.js)
      services/                  NEW
        stateMachine.js          the ONLY place that changes appointment status
        slotMatcher.js
        queueService.js          ordering and positions
        notificationGateway.js   interface plus fakeGateway with fail modes
        outboxService.js
        noteCrypto.js            AES-256-GCM for concern notes
        linkSigner.js            HMAC-SHA256 signed links
        auditService.js
      jobs/                      NEW
        matchQueue.js, expireHolds.js, scheduleReminders.js, dispatchOutbox.js,
        recoverStuck.js, escalationScan.js, heartbeat.js, purgeNotes.js
      routes/
        auth.js, appointments.js (existing, rewritten)
        queue.js, counselor.js, admin.js, manualReview.js, slots.js   NEW
      utils/crypto.js            (existing; password hashing)
      scripts/                   (existing; extend seed.js, add migrate.js, demo-reset.js)
      tests/                     (existing; add many, see Section 18)
      docs/schema.sql            keep as reference; migrations are the source of truth

Target Flutter layout:

    lib/
      main.dart                  rewritten: ProviderScope, MaterialApp.router
      core/
        config/app_config.dart   API_BASE_URL only
        api/api_client.dart      (move and extend existing)
        api/app_failure.dart     typed errors
        router/app_router.dart   go_router with guards
        theme/app_theme.dart     reuse existing indigo seed color
        widgets/                 async_state_view.dart, status_chip.dart, confirm_dialog.dart, responsive_scaffold.dart
      features/
        auth/        (login screen, session notifier, change password)
        student/     (home, new request, request detail, history)
        intake/      (queue, needs attention, manual review, availability view)
        counselor/   (my availability, assignments, assignment detail)
        admin/       (users, audit log, system health)

Delete: lib/file_converter_page.dart, lib/auth/auth_service.dart (mock), lib/counseling_queue/services/appointment_service.dart (simulation). Move reusable parts of the existing screens into the new feature folders.

---

## 5. ROLES AND PERMISSIONS (RBAC)

Roles are stored in users.role: student, intake_staff, counselor, admin. One role per user. Accounts are created by Admin or the seed script; there is NO public registration (controlled data only).

### 5.1 Student can
- Log in, log out, view own profile, change own password
- Create a request (own identity from the token)
- View own requests, status, and own queue position
- Accept or decline a slot offer on own request
- Request a reschedule and cancel own request (within the rules)

Student cannot: see other students, see the queue, see counselors' notes, see audit logs.

### 5.2 Intake Staff can
- View the full queue as metadata only: reference code, display code, category, urgency, status, preferred window, queue position, timestamps, escalation flag
- Run or override matching, proxy-confirm (rule 8.5), cancel with a coded reason, toggle urgency
- View and resolve escalations and manual-review items
- View open availability read-only

Cannot: read the concern note, edit availability, manage users.

### 5.3 Counselor can
- Create and delete own unbooked availability slots
- View requests assigned to them, including the decrypted concern note
- Confirm or decline an assignment
- Record attendance for own appointments after the allowed time

Cannot: see other counselors' assignments, see unassigned queue notes, manage users.

### 5.4 Admin can
- Create users, deactivate users, reset a password to a temporary one
- View audit logs and failed or dead notification items, view system health

Cannot: read the concern note, create requests, record attendance.

### 5.5 Identity shown to staff
Intake Staff and Admin see a pseudonymous display code (STU-0007) instead of the student number or full name, except Admin account-management screens, which show the name and email. The assigned counselor sees the student's full name.

### 5.6 Enforcement layers (all required)
1. Route middleware: authenticate, then authorize(role list).
2. Object-level checks in the route/service: ownership for students, assignment for counselors.
3. Query scoping: students always query with their own user id so other rows are never fetched.

A caller asking for an object they may not see gets 404 (not 403). A caller of the wrong role hitting a role-restricted route gets 403.

---

## 6. DATA MODEL (applied through numbered migrations)

All times in UTC in the database, shown in Asia/Manila in the UI. Use foreign keys, indexes, created_at and updated_at.

### 6.1 users (alter existing)
Existing: id, username, password_hash, role, student_id, created_at, updated_at.
Add: email (unique), first_name, last_name, display_code (unique, e.g. STU-0007, STF-0002, CNS-0003, ADM-0001), is_active (default 1), failed_login_count (default 0), locked_until (nullable), must_change_password (default 0), token_version (default 0), last_login_at.
Change role enum to: student, intake_staff, counselor, admin.
Keep student_id (format S-12345) only as the student number; it is no longer used to link appointments.

### 6.2 availability_slots (new)
id, counselor_id (FK users), starts_at, ends_at, status (open, held, booked, blocked), held_until (nullable), version (int, for optimistic locking), timestamps.
Rules: ends_at > starts_at; length exactly 30 or 60 minutes; no overlap for the same counselor; starts_at in the future at creation; at most 60 days ahead.
Indexes: (status, starts_at), (counselor_id, starts_at).

### 6.3 appointments (alter existing; one row is both request and appointment)
Add or change: reference_code (unique, e.g. CQ-2026-000123), student_user_id (FK users, replaces the VARCHAR student_id linkage), category (academic, personal, career, other), urgency (normal, urgent), preferred_start_date, preferred_end_date, preferred_time_of_day (morning, afternoon, any), concern_note_enc (nullable TEXT, encrypted), status (Section 7), queue_position (nullable), slot_id (nullable FK), counselor_id (existing FK), match_attempts (default 0), reschedule_count (default 0), boosted (bool, set when returning from reschedule), attendance_status (pending, attended, no_show, excused; default pending), attendance_recorded_by (nullable FK), attendance_recorded_at, escalated_at (nullable), escalation_reason (nullable enum: queue_wait_exceeded, urgent_unmatched, notification_failed, attendance_unrecorded), cancel_reason_code (nullable enum, never free text), cancelled_by (nullable FK), version (int).
Remove from this table: retry_count and last_error (retries live in the outbox, G-15).
Status migration of existing rows: pending to queued, rescheduled to reschedule_requested, transient_failure to queued, permanent_failure_manual_review to manual_review, confirmed and cancelled unchanged. The old requested_time column is replaced by the preferred window plus slot times; migrate it into preferred_start_date and preferred_end_date.
Indexes: (status, urgency, created_at), (student_user_id), (counselor_id, status).

### 6.4 notification_outbox (new)
id, appointment_id (FK), type (confirmation, reminder_24h, reminder_2h, reschedule_notice, cancellation_notice, escalation_notice), recipient_user_id (FK), scheduled_for, status (pending, processing, sent, failed_retrying, dead), attempts (default 0), max_attempts (default 3), next_attempt_at, last_error_code (code only, never a message), idempotency_key (unique), sent_at, timestamps.

### 6.5 manual_review_items (new)
id, source_type (notification, matching, attendance), source_id, appointment_id, reason_code, status (open, in_progress, resolved), assigned_to (nullable FK), resolution_code (nullable), resolved_at, timestamps.

### 6.6 audit_logs (alter existing)
Existing: id, user_id, action, resource_type, resource_id, details JSON, created_at.
Add: actor_role (or "system"), correlation_id, from_state, to_state, ip_address. The details JSON uses an allow-list of keys only: reason_code, slot_id, from, to, attempt, proxy, outbox_id. Never content. Append-only: no update or delete code paths; document that the production DB user should not have UPDATE/DELETE on this table.

### 6.7 Migration tooling
Create backend/scripts/migrate.js that applies backend/db/migrations/*.sql in order and records applied files in a schema_migrations table. Provide npm scripts: migrate, seed, demo:reset, worker.

---

## 7. STATE MACHINE (appointment lifecycle)

### 7.1 Statuses
- queued: submitted, waiting for a match
- matched: a slot is HELD; waiting for student acceptance and counselor confirmation
- confirmed: appointment confirmed; slot booked
- reschedule_requested: transitional; slot released; returns to queued automatically
- completed: attended (terminal)
- no_show: did not attend (terminal)
- cancelled: cancelled by student or staff, or excused (terminal)
- manual_review: automation failed permanently; a human must act

### 7.2 Allowed transitions (anything else returns 409 INVALID_STATE_TRANSITION)
- new to queued: student creates a request
- queued to matched: matcher or intake staff (slot becomes held for 24h)
- matched to confirmed: requires BOTH student acceptance AND counselor confirmation (either order; the second one completes it)
- matched to queued: student declines, counselor declines, or the hold expires (slot back to open, match_attempts + 1)
- confirmed to reschedule_requested: student or intake staff, only 12 hours or more before start
- reschedule_requested to queued: automatic, with boosted = true
- confirmed to completed: counselor records attended
- confirmed to no_show: counselor records no_show, only after start plus 15 minutes
- confirmed to cancelled: counselor records excused (cancel_reason_code excused_absence)
- queued, matched, confirmed, reschedule_requested to cancelled: student (own) or intake staff (any)
- any non-terminal to manual_review: system only, on permanent automation failure or 3 failed match attempts
- manual_review to queued, matched, or cancelled: intake staff resolution only
- Terminal: completed, no_show, cancelled. No transitions out.

### 7.3 Implementation rule
All status changes go through ONE function, services/stateMachine.js transition(appointmentId, toState, actor, context). Routes and jobs never run UPDATE ... SET status directly. The function validates the transition and actor permission, runs in a DB transaction with SELECT ... FOR UPDATE, bumps version, writes the audit row, and enqueues any required notification. A concurrent loser gets 409 CONCURRENT_MODIFICATION.

---

## 8. BUSINESS RULES

### 8.1 Intake
- A student may have at most 1 ACTIVE request (queued, matched, confirmed, reschedule_requested, manual_review). Violation: 422 ACTIVE_REQUEST_EXISTS.
- At most 3 requests per rolling 30 days (cancelled ones count). Violation: 422 REQUEST_LIMIT_REACHED.
- preferred_start_date is today or later; preferred_end_date is on or after start and at most start plus 30 days.
- concern_note optional, max 500 characters, control characters stripped, stored encrypted.
- Urgent is a flag the student may tick or staff may toggle. It only affects queue order, never bypasses rules.
- The intake form must show a static notice: "This system is not for emergencies. If you are in immediate danger, contact campus security or local emergency services." Static text only. The system does not scan the note.

### 8.2 Queue ordering (computed, never manually dragged)
Sort ascending by: urgency (urgent first), then boosted requests (returning from reschedule) before normal ones, then created_at (oldest first). queue_position is recalculated after every change and stored. Students see only their own position. Staff see all.

### 8.3 Offer and confirmation
- A matched student may Accept or Decline within 24 hours.
- The assigned counselor may Confirm or Decline.
- Both Accept and Confirm are required for confirmed. If the counselor has not responded after 12 hours, intake staff may proxy-confirm (audit metadata proxy = true).
- Any decline returns the request to queued and the slot to open. After 3 failed match attempts: manual_review.
- On confirmed: enqueue the confirmation notification and schedule the two reminders.

### 8.4 Rescheduling
- Only from confirmed and only 12 hours or more before starts_at, otherwise 422 RESCHEDULE_WINDOW_CLOSED.
- Max 2 reschedules per request, otherwise 422 RESCHEDULE_LIMIT_REACHED.
- Effects: slot to open, pending reminders superseded, request goes reschedule_requested then queued with boosted = true, reschedule_count + 1, reschedule_notice enqueued.

### 8.5 Cancellation
- Student: own request any time before start; within 12 hours of start the reason code is late_cancellation (informational only).
- Intake staff: any non-terminal request with a cancel_reason_code from this fixed list: student_request, counselor_unavailable, duplicate_request, invalid_request, excused_absence, late_cancellation, system_unavailable. NO free-text reasons anywhere.
- Effects: slot to open, pending outbox items superseded, cancellation_notice enqueued.

### 8.6 Attendance
- Only the assigned counselor records attendance, only after starts_at.
- attended gives completed. no_show is allowed only after starts_at plus 15 minutes. excused gives cancelled with excused_absence.
- If no attendance is recorded 2 hours after ends_at, automation escalates (attendance_unrecorded) and creates a manual-review item. It never marks attendance itself.
- Editing attendance after recording is out of scope (documented limitation).

### 8.7 Availability rules (counselor)
Slots are future only, 30 or 60 minutes, non-overlapping, up to 60 days ahead. A slot can be deleted only if open; held or booked slots return 409 SLOT_IN_USE.

### 8.8 No-availability path
If there are no open slots, the student still submits successfully and sees: "No counselors are available right now. You have been added to the queue and will be notified when a slot is matched." The request stays queued. This is a normal state, not an error.

---

## 9. AVAILABILITY MATCHING (services/slotMatcher.js)

Deterministic and unit-testable.

Input: a queued appointment. Output: a slot or null.
1. Candidate slots: status open, starts_at at least 24 hours from now, inside the preferred window (Asia/Manila), matching preferred_time_of_day (morning = before 12:00, afternoon = 12:00 or later, any = no filter), counselor active.
2. Order by earliest starts_at, then the counselor with the fewest held or booked slots in the next 7 days, then the lowest counselor id (final tie-break).
3. Take the first. In one transaction re-check the slot is still open (version check), set slot held with held_until = now + 24h, set the appointment matched with slot_id and counselor_id.
4. If none: stay queued, match_attempts + 1. If queued longer than 48h (urgent: 4h), escalate (Section 10.5).

---

## 10. AUTOMATION (Week 13, SA7)

### 10.1 Trigger decision (write as ADR-001)
Hybrid trigger. Event-driven for state changes (queue recalculation and the confirmation notice happen right after a transition commits). Scheduled for time-based work (matching sweep, reminders, hold expiry, outbox dispatch, escalation, attendance check) and as a safety net if an event is missed. Both run in backend/worker.js, a SEPARATE process from the API (document how to start it).

### 10.2 Scheduled jobs (backend/jobs, started by worker.js with node-cron)
- matchQueue: every minute, process queued items in queue order using the matcher
- expireHolds: every minute, held_until passed means slot open and request back to queued (audit action hold.expired)
- scheduleReminders: every 5 minutes, ensure each confirmed appointment has reminder_24h and reminder_2h outbox rows; idempotent through idempotency_key = appointmentId:type:starts_at epoch
- dispatchOutbox: every minute, send due rows
- recoverStuck: every 5 minutes, rows stuck in processing for more than 5 minutes return to failed_retrying
- escalationScan: every 5 minutes (Section 10.5)
- heartbeat: every minute, store last-run time (a heartbeat table or row) for the health endpoint
- purgeNotes: daily, set concern_note_enc to NULL for requests that have been terminal for 30 days

Every job uses a lock (SELECT ... FOR UPDATE SKIP LOCKED or a named lock) so two worker instances cannot double-process, and writes structured log lines.

### 10.3 Reminders
- reminder_24h at starts_at minus 24h, reminder_2h at starts_at minus 2h.
- If an appointment is confirmed too late for a reminder, skip it (never send late).
- On reschedule or cancel, pending reminders are superseded (status dead, code superseded).
- Message text uses FIXED templates only: "Reminder: you have an appointment at the Counseling Office on {date} at {time}. Reference: {reference_code}. To change it, log in to the portal." No category, no note, no specialization.

### 10.4 Retry and recovery policy (write as ADR-002)
The gateway is behind an interface (services/notificationGateway.js). Only a FAKE gateway exists; it writes "sent" to a log or table and never contacts a real service. It reads GATEWAY_FAIL_MODE from the environment: none, transient, permanent, flaky (fails the first 2 attempts, then succeeds). This gives on-demand evidence.

Error classes:
- Transient (timeout, 5xx, connection refused): retry.
- Permanent (invalid recipient, 4xx, template error): no retry.

Policy: max 3 attempts, backoff 1 minute then 5 minutes then 15 minutes, with plus or minus 20 percent jitter. Values come from env (RETRY_MAX_ATTEMPTS, RETRY_BACKOFF_SECONDS), not hardcoded.

Flow:
1. Dispatcher selects rows in pending or failed_retrying with next_attempt_at at or before now, marks them processing.
2. Success: status sent, sent_at set, audit notification.sent.
3. Transient failure with attempts below max: failed_retrying, attempts + 1, next_attempt_at set, log notification.retry.
4. Transient at max attempts, or any permanent failure: status dead, create a manual_review_items row, set escalation_reason notification_failed. If the dead item was a confirmation, set the appointment to manual_review; for reminders only raise the manual-review item.
5. Idempotency: never send the same idempotency_key twice (unique constraint plus a check for sent).
6. Crash recovery: recoverStuck as above.

Required evidence (Week 13):
- One recovered transient failure: GATEWAY_FAIL_MODE=flaky, log shows attempt 1 fail, attempt 2 fail, attempt 3 success, row ends sent.
- One permanent failure routed for human action: GATEWAY_FAIL_MODE=permanent, row ends dead, a manual_review_items row exists, and it appears on the Intake Staff Manual Review screen.

### 10.5 Escalation
- Queue wait over 48h (urgent: 4h) with no match: set escalated_at and reason, show a red "Escalated" badge and list it on the Needs Attention screen.
- 3 failed match attempts: manual_review.
- Dead confirmation notification: manual_review.
- Unrecorded attendance 2h after end: escalation plus manual-review item, notice to the counselor.
- Escalation notices carry only the reference code and a reason code, never counseling content.

### 10.6 Structured logging
Reuse middleware/logger.js (JSON lines) and add a dedicated automation logger or a "job" field. Required fields: timestamp, level, event, correlation_id, job, appointment_id (numeric), outbox_id, attempt, outcome, error_code, duration_ms. Events: queue.match.success, queue.match.none_available, hold.expired, reminder.scheduled, notification.sent, notification.retry, notification.dead, escalation.raised, manual_review.created, job.recovered.
Forbidden in any log: concern note, category, student name, email, password, tokens, full request bodies.

### 10.7 Maintainability note (deliverable)
One short document: where each job lives, how to add a notification type (enum value, template, scheduling rule), how to change retry settings (env vars), how to replay a dead item (manual-review resolve with retried_notification re-enqueues it).

---

## 11. API CONTRACT (REST JSON, prefix /api, existing mounts kept)

### 11.1 Conventions
- Authorization: Bearer token. Every response carries header X-Correlation-Id.
- Pagination: page and per_page (max 50), response has data and meta.
- Standard error format on ALL errors (G-16):

    { "error": { "code": "VALIDATION_FAILED", "message": "The given data was invalid.", "fields": { "preferred_start_date": ["Must be today or later."] }, "correlation_id": "uuid" } }

- Codes: 400 malformed, 401 UNAUTHENTICATED or TOKEN_EXPIRED, 403 FORBIDDEN or PASSWORD_CHANGE_REQUIRED, 404 NOT_FOUND, 409 INVALID_STATE_TRANSITION, CONCURRENT_MODIFICATION or SLOT_IN_USE, 422 business or validation errors, 423 ACCOUNT_LOCKED, 429 RATE_LIMITED (with Retry-After), 500 SERVER_ERROR (generic message, never a stack trace), 503 SERVICE_UNAVAILABLE.

### 11.2 Endpoints

Auth (/api/auth)
- POST /login: username, password returns token, expires_at, user {id, display_code, first_name, role, must_change_password}
- POST /logout: increments token_version, invalidating the token
- GET /me
- POST /change-password: current_password, new_password (min 10 characters, upper, lower, digit, not equal to old)

Student and shared (/api/appointments)
- POST /: category, urgency, preferred_start_date, preferred_end_date, preferred_time_of_day, concern_note (optional). The student is taken from the token. The body must NOT accept student identity, status, or counselor fields.
- GET /mine
- GET /:id (own only, else 404)
- POST /:id/accept-offer, POST /:id/decline-offer
- POST /:id/reschedule
- POST /:id/cancel

Intake Staff (/api/queue and /api/manual-review)
- GET /queue (filters status, urgency, escalated; metadata only)
- GET /queue/:id
- POST /queue/:id/match (slot_id optional; empty body runs the matcher)
- POST /queue/:id/confirm (proxy confirm)
- POST /queue/:id/cancel (cancel_reason_code)
- PATCH /queue/:id/urgency
- GET /manual-review, POST /manual-review/:id/claim, POST /manual-review/:id/resolve (resolution_code: requeued, rematched, cancelled, contacted_student_offline, retried_notification)
- GET /slots/open (read-only)

Counselor (/api/counselor)
- GET /slots, POST /slots, DELETE /slots/:id
- GET /assignments (includes the decrypted concern note)
- POST /assignments/:id/confirm, POST /assignments/:id/decline
- POST /assignments/:id/attendance (attendance_status)

Admin (/api/admin)
- GET and POST /users, PATCH /users/:id (activate or deactivate), POST /users/:id/reset-password
- GET /audit-logs (filters: actor, action, entity, date range)
- GET /failed-notifications

System
- GET /health: public, returns status, db status, worker heartbeat age in seconds, version. No sensitive data.

The old PATCH /api/appointments/:id is REMOVED (G-07). Status changes happen only through the action endpoints above.

### 11.3 Response shaping
Use explicit mapper functions per role so fields are allow-listed. The student mapper omits internal fields. The queue mapper for intake staff and admin NEVER includes the concern note. Only the counselor assignment mapper includes it, and only for the assigned counselor. Write a test per mapper proving the field is absent where required.

---

## 12. AUTHENTICATION (Week 14)

Keep JWT bearer tokens (already implemented) and harden them.
- config/app.js must validate at startup: JWT_SECRET present and at least 32 characters, NOTE_ENCRYPTION_KEY present (32 bytes, base64), LINK_SIGNING_SECRET present; otherwise exit with a clear error (G-10).
- Passwords: bcrypt with cost 12 (raise from 10). Never store or log plaintext. For unknown usernames, still run a dummy bcrypt compare so response timing does not reveal which usernames exist.
- JWT payload: id, role, token_version. Expiry 120 minutes (JWT_EXPIRES_IN=2h). On every request the authenticate middleware loads the user and rejects if is_active is false or token_version differs (this also gives deactivation and logout effect immediately).
- Expired token: 401 TOKEN_EXPIRED. Invalid or tampered token: 401 UNAUTHENTICATED.
- Lockout: 5 failed attempts within 15 minutes locks the account for 15 minutes (locked_until), response 423 ACCOUNT_LOCKED. Reset the counter on success.
- Rate limiting (express-rate-limit): login 10 requests per minute per IP, general API 60 per minute per user or IP, 429 with Retry-After.
- Generic failure message: "Invalid username or password."
- must_change_password: while true, only /auth/change-password, /auth/me, /auth/logout are allowed (403 PASSWORD_CHANGE_REQUIRED otherwise).
- Audit: login.success, login.failed (by user id when known, never the attempted password), account.locked, logout.

### 12.1 Where cryptography is used and why (write as ADR-003)
- Hashing (bcrypt): passwords. Objective: one-way storage.
- Encryption at rest (AES-256-GCM, Node crypto, key from NOTE_ENCRYPTION_KEY, random 12-byte IV per note, stored as iv.tag.ciphertext in base64): concern_note only. Objective: confidentiality of the one sensitive free-text field.
- Message authentication (HMAC-SHA256 with LINK_SIGNING_SECRET and crypto.timingSafeEqual): signed deep links in reminders, format /requests/{id}?exp={unix}&sig={hex}. Objective: integrity and expiry. A link only opens the login screen then the request; it never grants access by itself.
- TLS (HTTPS): transport confidentiality for all traffic in deployed environments.
- Deliberately NOT used: custom ciphers, encrypting non-sensitive fields, storing keys in the repository.

---

## 13. AUTHORIZATION CHECKLIST

- authorize(...roles) on every route that is role-restricted; authenticate on everything except /auth/login and /health.
- Ownership checks: students only ever query WHERE student_user_id = token user id. Counselors only see WHERE counselor_id = token user id.
- viewConcernNote rule: allowed only if the user is a counselor, the appointment counselor_id equals that user id, and status is matched, confirmed, completed, or no_show. Each view writes an audit row concern_note.viewed.
- Never accept status, student_user_id, counselor_id, role, or is_active from a request body on create or update routes (mass-assignment protection). Whitelist fields explicitly.
- IDOR: for every :id route, user B requesting user A's object gets 404.
- Demonstrations to capture (Week 14): altered token returns 401; expired token returns 401 TOKEN_EXPIRED; student calling /api/queue returns 403; student fetching another student's request returns 404; tampered signed link returns 403 INVALID_SIGNATURE; expired signed link returns 403 LINK_EXPIRED; deactivated user returns 401 immediately.

---

## 14. SECURITY AND DATA MINIMIZATION

### 14.1 Transport and configuration
- HTTPS everywhere in deployed environments, HSTS through helmet, redirect HTTP to HTTPS. Local dev may use HTTP.
- All secrets in environment variables. .env is git-ignored. Provide backend/.env.example with placeholders only and run a secret scan (for example gitleaks) and keep the output as evidence.
- CORS only to FRONTEND_ORIGIN (already configured; keep it strict).
- Keep helmet; add a conservative Content-Security-Policy for the web host and Referrer-Policy no-referrer.

### 14.2 Input and output
- Every write endpoint validates with express-validator AND checks the result through middleware/validate.js (G-09). Reject unknown or forbidden fields. Parameterized SQL only. The dynamic SET builder in models/appointment.js update() must only accept a fixed whitelist of column names.
- Output is JSON only. Flutter renders notes as plain text, never HTML.
- Production: NODE_ENV=production, generic 500 messages with the correlation id.

### 14.3 Safe logging
- Add a redaction step in middleware/logger.js: drop or mask the keys password, token, authorization, concern_note, note, email, name, studentId, category, body. Unknown nested objects are not logged wholesale.
- Failed login logs must not include the attempted username when the account does not exist.
- Add a Jest test that creates a request with a unique note string and fails if that string appears in captured log output or in any audit row.

### 14.4 Data minimization and retention
- Collect only: name, email, student number, coarse category, preferred window, optional short note.
- Notifications carry no counseling content. Staff see display codes.
- Notes are purged 30 days after the request becomes terminal (purgeNotes job). Document this in the README.

### 14.5 Residual risk register (docs/residual-risk.md)
For each: likelihood, impact, mitigation, accepted or not. Include: token held in browser memory, APP key compromise exposing notes, no MFA, fake gateway never tested against a real provider, single worker instance, attendance corrections out of scope, bcrypt timing and rate-limit bypass behind proxies.

---

## 15. FLUTTER WEB FRONTEND

### 15.1 Architecture
- Feature-first folders (Section 4). Each feature: data (API calls and DTOs), state (Riverpod providers or notifiers), ui (screens and widgets).
- core/api/api_client.dart: keep using the http package. Base URL from --dart-define=API_BASE_URL (default http://localhost:3000 for local). Adds the bearer header, maps the standard error JSON into a typed AppFailure (validation, unauthorized, forbidden, notFound, conflict, network, server, rateLimited, locked), and on 401 clears the session and routes to /login?reason=expired.
- Token storage: in memory only (decision recorded as a residual risk: a page refresh logs the user out). Notes and tokens are cleared on logout.
- go_router redirect guard: unauthenticated goes to /login; must_change_password goes to /change-password; wrong-role route goes to /forbidden.
- Responsive breakpoints: mobile under 600, tablet 600 to 1024, desktop above 1024 (LayoutBuilder). Navigation rail on desktop, drawer or bottom nav on mobile. Tables become card lists on mobile.
- Accessibility: field labels, contrast, keyboard navigation, semantic labels on icon buttons, status shown with icon AND text (the existing status chip style is good; keep it).
- Use the existing indigo seed color (0xFF6366F1) and card style from queue_status_screen.dart. Replace deprecated withOpacity with withValues(alpha: ...).

### 15.2 Required UI states on EVERY data screen (build shared widgets/async_state_view.dart)
Loading, Empty (message plus next action), Success, Validation error (field-level from the server), Unauthorized or expired (session expired message then login), Forbidden (clear "You don't have access" screen), Network error (Retry button), Server error (generic message plus correlation id plus Retry). Submit buttons disable while submitting. Never show raw server error text or exception strings to the user (G-22).

### 15.3 Screens
Shared: /login, /change-password, /forbidden, /session-expired, /not-found.

Student
- StudentHome: active request card (status chip, queue position, next appointment) or a "Request an appointment" button
- NewRequestScreen: safety notice, category, urgency, date range, time of day, optional note with 500-character counter; client validation mirrors server rules and server errors still display. No student id field (G-06); identity comes from the login.
- RequestDetailScreen: status timeline, offered slot with Accept and Decline when matched, Reschedule and Cancel only when allowed (handle server 422 too), confirmation dialog for destructive actions
- MyHistoryScreen: past requests (rework of the existing queue_status_screen, now loading from the API)

Intake Staff
- QueueScreen: filters, badges, queue position, row actions (Match, Confirm, Cancel with reason picker, Toggle urgency). No concern note anywhere.
- NeedsAttentionScreen: escalated plus manual-review items
- ManualReviewScreen: claim and resolve with a resolution code, shows reason codes and attempt count only
- AvailabilityViewScreen: read-only open slots

Counselor
- MyAvailabilityScreen: create and delete slots with overlap and length validation messages
- AssignmentsScreen: pending (confirm or decline), upcoming, past needing attendance
- AssignmentDetailScreen: concern note as plain text with a visible "Confidential" label; attendance buttons only when allowed

Admin
- UsersScreen (create, deactivate, reset password), AuditLogScreen (filters), SystemHealthScreen (reads /health and failed notifications)

### 15.4 UX rules
Dates in Asia/Manila, 12-hour format (for example "Tue, Nov 17, 2026 at 2:00 PM"). Destructive actions need confirmation. Notes are never cached locally. Show reference codes, not student numbers, on staff screens.

---

## 16. KEY WORKFLOWS

### 16.1 Normal path (the demo path, must work flawlessly)
1. Counselor logs in and creates open slots for next week.
2. Student logs in and submits a request (normal urgency, any time, next 14 days).
3. API validates, status queued, position shown, audit request.created.
4. Worker matchQueue runs, the matcher holds a slot, request becomes matched.
5. Student Accepts, counselor Confirms, request becomes confirmed, slot booked, confirmation notice queued, two reminders scheduled.
6. Dispatcher sends the confirmation through the fake gateway, row becomes sent.
7. 24h and 2h before start, reminders are sent.
8. Counselor records attended, request becomes completed.
9. The audit log shows the full chain and Admin can view it.

### 16.2 Reschedule path
Confirmed, student taps Reschedule (12h or more before), slot freed, reminders superseded, queued with boost, new match, accept, confirm, new reminders.

### 16.3 Cancellation path
Student cancels, slot freed, cancellation notice, terminal cancelled. Staff cancellation requires a reason code.

### 16.4 Attendance path
Counselor records attended, no_show, or excused after the allowed time. A missing record escalates after 2h.

### 16.5 Invalid-input paths (each needs a test and a screenshot)
Past date, end before start, window over 30 days, note over 500 characters, bad enum, second active request, 4th request in 30 days, overlapping slot, 45-minute slot, reschedule within 12h, student trying to pass another student's identity.

### 16.6 Unauthorized paths
No token, expired token, tampered token, wrong role, IDOR attempt, deactivated user, locked account, counselor viewing another counselor's assignment, student trying to PATCH a status.

### 16.7 Unavailable-service paths
No open slots (stays queued with message), gateway down (retry then manual review), database unreachable (503 generic, Flutter shows server-error state), worker stopped (health shows stale heartbeat as degraded).

### 16.8 Recovery paths
Hold expiry back to queue, stuck processing rows recovered, manual-review resolution by intake staff, rollback rehearsal (Section 20).

---

## 17. SEED DATA (fictional only; extend scripts/seed.js)

- 1 admin: username admin1
- 2 intake staff: staff1, staff2
- 3 counselors: counselor1 to counselor3
- 12 students: student1 to student12 with fictional names and student numbers S-10001 to S-10012
- Emails use the .test domain so nothing can ever reach a real address.
- Passwords: one documented DEV-ONLY password in the seed, printed in the README as dev-only, never reused elsewhere. Hash it with the bcrypt cost used by the app.
- Availability: each counselor gets 10 open slots over the next 14 days (mix of 30 and 60 minutes, morning and afternoon).
- A few sample requests so screens are not empty: 2 queued, 1 matched, 2 confirmed, 1 completed, 1 cancelled, 1 manual_review.
- npm run demo:reset drops demo data and reseeds for demos and UAT. It must refuse to run when NODE_ENV=production.

---

## 18. TESTING PLAN (Week 15, IA6)

### 18.1 Traceability
Maintain docs/test-traceability.md as a list mapping Requirement ID to Test IDs. IDs: FR-xx functional, BR-xx business rule, SEC-xx security, REL-xx reliability, UI-xx frontend. Every rule in Sections 8 to 14 gets an ID and at least one test.

### 18.2 Backend tests (Jest plus supertest, test database only)
- Functional: create request, queue ordering (urgent, boosted, oldest), matcher choice and tie-break determinism, confirm needs both parties, decline returns to queue, reschedule and cancel effects, attendance transitions
- Invalid input and boundaries: date window edges (today, plus 30, plus 31), note 500 vs 501, slot length 29/30/60/61, reschedule at 12h vs 11h59m, 3rd vs 4th request in 30 days, reschedule count 2 vs 3, no-show grace boundary
- Authentication: login success and failure, lockout after 5 and unlock, token expiry, tampered token, logout invalidates, rate limit 429, must-change-password gating, server refuses to start without a strong secret
- Authorization: a data-driven matrix of every endpoint by every role; IDOR tests; concern note absent from student, intake, and admin responses; deactivated user blocked immediately; student cannot set status or identity through the body
- Reliability: retry schedule with a fake clock, transient recovered after 2 failures, permanent goes dead plus manual review, no double send (idempotency), stuck-processing recovery, hold expiry, concurrency (two accepts on one slot: one wins, one gets 409)
- Security: log-leak test (note text never in logs or audit rows), signed link tamper and expiry, security headers present, CORS rejects unknown origin, production config has no debug output
- Interoperability: responses match docs/openapi.yaml; the error format is identical across all error codes

### 18.3 Flutter tests
Widget tests for async_state_view (all 8 states), form validation tests for NewRequestScreen, notifier tests with a mocked ApiClient (success, validation error, 401, network error, 500), router guard tests (unauthenticated, wrong role, must-change-password), responsive layout tests at 400, 800, and 1280 pixel widths. Replace the default widget_test.dart.

### 18.4 Defect handling
docs/defects.md: ID, description, severity (P1 to P3), found-by test, fix commit, retest result. Rerun the original failing test after each fix and keep the output as regression evidence.

---

## 19. PHASED BUILD ORDER (give the AI one phase at a time)

Each phase ends with acceptance checks. Do not continue until they pass.

### Phase 0: Cleanup and real connection (closes G-01 to G-05)
- Read the files named in Section 3 before changing anything.
- Remove lib/file_converter_page.dart, the MyHomePage template in main.dart, the mock AuthService, the simulated AppointmentService, and mockJwtSecret from AppConfig.
- Add flutter_riverpod, go_router, intl to pubspec.yaml. Build core/ (api client, failures, router, theme, shared widgets) and a real login screen calling POST /api/auth/login, with in-memory session and role-based home placeholders.
- Backend: add .env.example, make sure the existing server runs against the local MySQL, run the existing tests.
- Acceptance: Flutter logs in against the REAL backend with a seeded user and lands on a role home; wrong password shows the right error state; existing backend tests still pass.

### Phase 1: Fix the existing backend security holes (G-06 to G-16)
- Implement standard error format, requestContext (correlation id), validate middleware, rate limits, strict config validation, user lookup per request with is_active and token_version, lockout, logout, change-password, logger redaction.
- Rewrite routes/appointments.js: identity from the token, 404 for foreign objects, remove PATCH status, whitelist update fields.
- Acceptance: tests prove G-06 (cannot create for another student), G-07 (student cannot self-confirm), G-08 (404 not 403), G-09, G-10, G-11 all fixed.

### Phase 2: Schema migration and core workflow
- scripts/migrate.js and migrations for Section 6, including the status and column migration of existing rows. New models and services/stateMachine.js, queueService.js, slotMatcher.js, auditService.js.
- Routes: appointments (student actions), counselor slots and assignments, queue (intake).
- Flutter: student screens, counselor availability and assignments, intake queue.
- Acceptance: the normal path in Section 16.1 works manually in the browser up to confirmed and attendance (without automation, run the match through POST /queue/:id/match).

### Phase 3: Reschedule, cancellation, attendance
- Implement Sections 8.4 to 8.6 with all boundaries and 422 codes; Flutter buttons enabled only when allowed, server errors handled.
- Acceptance: Sections 16.2 to 16.4 work and boundary rules return the exact codes.

### Phase 4: Automation (SA7 evidence)
- worker.js and all jobs, outbox, fake gateway with fail modes, retry and recovery, escalation, manual-review items and Intake screens, automation log fields.
- Capture: flaky-mode recovery log excerpt, permanent-failure to manual-review screenshot, scheduler running, Flutter screen-flow diagram, API contract, ADR-001 and ADR-002, maintainability note.
- Acceptance: the two required demonstrations in Section 10.4 reproduce on demand.

### Phase 5: Secure integration (SA8 and IA5)
- noteCrypto (encrypted concern notes), response mappers, signed reminder links, security headers, CORS check, HTTPS config, secret scan, safe-logging test, audit coverage, ADR-003, residual-risk register.
- Acceptance: every demonstration in Section 13 produces the documented response.

### Phase 6: Testing and hardening (IA6)
- Implement Section 18 fully, traceability file, defects log, fix and regression rerun.
- Acceptance: all tests pass and every requirement ID is traced.

### Phase 7: Performance and deployment (Week 16)
- Workload models: ordinary = 20 concurrent users with mixed reads and 1 new request per minute; peak = 100 concurrent users plus a burst of 50 requests in 5 minutes with the worker running. Extend the existing backend/scripts/load-test.js or use k6. Capture p50, p95, p99 latency, throughput, error rate, CPU and memory (docker stats), outbox backlog depth.
- Monitoring: extend /health with worker heartbeat age and failed notification count; document alert thresholds.
- Compare local and deployed environments in docs/deployment-evaluation.md.
- Rollback rehearsal: deploy v1, deploy v2 with a deliberate break, roll back (existing rollback.sh via Git Bash, WSL, or Docker; or previous image plus migration rollback), verify with health and smoke tests, record timings.
- Issue a conditional readiness recommendation with limitations. Add any DB indexes the measurements justify and re-measure.

### Phase 8: UAT, documentation, evaluation (Week 17, SA9 and AS3)
- UAT scenarios recorded in docs/uat-report.md (ID, role, steps, expected, actual, pass or fail, disposition, retest): UAT-01 submit and see queue position, UAT-02 matching and confirmation, UAT-03 reschedule, UAT-04 cancellation, UAT-05 attendance, UAT-06 no availability message, UAT-07 unauthorized access, UAT-08 notification failure to manual review, UAT-09 session expiry, UAT-10 phone-width browser.
- Complete docs/openapi.yaml for every endpoint, schemas, errors, auth scheme.
- Architecture alternatives with a final recommendation (polling vs WebSocket, DB-backed outbox vs Redis queue, JWT vs cookie session), known limitations, maintenance plan (dependency updates, key rotation, backup and restore, log retention, failed-job runbook).
- Rewrite docs/week13_sa7_evidence.md and docs/week14_sa8_ia5_evidence.md so they describe the REAL system (they currently describe the mock). Final README per Section 21.

### Phase 9: Final defense prep (Week 18, E3)
- Demo script (10-minute path), prepared fallback (recorded video, screenshots, local run with seeded data), evidence map (requirement to evidence file), contribution records, reflection, viva answer sheet (Section 22).
- Acceptance: a fresh clone plus the README produces a working demo in under 15 minutes.

---

## 20. DEPLOYMENT AND OPERATIONS

- Environments: local and a deployed evaluation environment with HTTPS. Configuration only through environment variables.
- Env var names (placeholders only in .env.example): NODE_ENV, PORT, DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME, DB_NAME_TEST, JWT_SECRET, JWT_EXPIRES_IN, NOTE_ENCRYPTION_KEY, LINK_SIGNING_SECRET, CORS_ORIGIN (or FRONTEND_ORIGIN), GATEWAY_FAIL_MODE, RETRY_MAX_ATTEMPTS, RETRY_BACKOFF_SECONDS, LOG_LEVEL.
- Processes: API (node server.js) and worker (node worker.js). Update docker-compose.yml to run both, plus MySQL.
- Flutter build: flutter build web --release --dart-define=API_BASE_URL=https://your-api-host
- Health: /health used by the host; document the expected output.
- Backup and restore: document a DB dump and restore and test it once.
- Rollback: keep the previous release artifact and document verified steps and timing.

---

## 21. README REQUIREMENTS

Purpose; architecture diagram; prerequisites; backend and Flutter setup; running migrations and seeds; starting the API and the worker; switching GATEWAY_FAIL_MODE; running all tests; building and deploying; seeded dev accounts (dev-only); security notes; data-retention note; known limitations; folder map; links to OpenAPI and ADRs; contribution record.

---

## 22. TECHNICAL DEFENSE PREPARATION (E3 viva)

The student must be able to explain each of these in their own words. The AI writes a short answer sheet in docs/viva-notes.md for the student to learn and rewrite:
- Why a hybrid trigger (event plus schedule), and why a separate worker process?
- How does the state machine prevent illegal transitions, and why is it the only writer of status?
- How does matching choose a slot, and why is it deterministic?
- What happens if two users take the same slot (locking and versions)?
- Why 404 instead of 403 for other users' objects?
- What is encrypted, hashed, or signed, and why only those?
- How do retry and backoff work; transient vs permanent; what is idempotency?
- How do you guarantee no counseling content leaks into logs or notifications?
- Which security holes did the first version have (G-06, G-07) and how were they found and fixed?
- What did performance testing reveal and what changed?
- What are the residual risks and what is needed before real use?

---

## 23. DEFINITION OF DONE

Functional
- Normal path works from the browser with seeded data, through the real backend
- Reschedule, cancellation, and attendance work with all boundary rules
- Unavailable-service and invalid-input paths behave as specified

Security
- Auth, lockout, rate limit, token expiry, logout invalidation verified
- Every endpoint by every role tested; IDOR tests pass
- Concern note encrypted and visible only to the assigned counselor
- No counseling content in logs, notifications, URLs, errors, or audit rows
- No secrets in the repository; no JWT secret in the Flutter app; secret scan clean
- HTTPS in the deployed environment; security headers set

Automation
- Worker and all jobs run; transient recovery evidence captured; permanent failure to manual review evidence captured; escalation and hold expiry demonstrated

Quality
- Backend and Flutter tests pass; traceability complete; defects logged and retested
- Performance report and rollback rehearsal recorded; UAT report with dispositions

Documentation
- OpenAPI, architecture and data-flow diagrams, ADRs, residual risks, maintenance plan, README, known limitations, corrected Week 13 and Week 14 evidence docs, contribution records, demo script and fallback

---

## 24. ANTI-PATTERNS THE AI MUST AVOID

- Changing appointment status anywhere except services/stateMachine.js
- Trusting studentId, status, role, or counselor fields from a request body
- Returning the concern note from any endpoint except the assigned counselor's assignment response
- Free-text cancellation reasons or any free-text field other than the concern note
- Logging request bodies, notes, emails, tokens, or exception messages that may contain note text
- Showing raw exception or server error strings in the Flutter UI
- Putting any secret (JWT secret, keys) into Flutter code or the repository
- Sending real email or SMS, or connecting to real services
- Unbounded retries, or retrying permanent errors
- Auto-marking attendance
- Adding features not in this guide before the required flow is finished
- Rewriting working files wholesale when a small patch is enough; patching without reading the file first
- Tests that only assert 200 OK; tests must assert state, side effects (audit and outbox rows), and negative cases
- Leaving the Week 13 and Week 14 evidence docs describing a mock that no longer exists

---

## 25. HOW THE STUDENT SHOULD PROMPT THE AI WITH THIS FILE

Attach or paste this file once, then use prompts such as:
- "Read docs/PROJECT4_MASTER_BUILD_GUIDE.md. Execute Phase 0 only. Stop after the acceptance checks and tell me what to run and screenshot."
- "Execute Phase 1. Do not start the schema migration yet."
- "Review the code from Phase 4 against Sections 10.4 and 10.6 and list every violation, then fix them."
- "Audit the whole project against Section 23 and list every unchecked item."
- "Write the Section 18 authorization matrix tests for every endpoint and every role."

When the AI drifts, reply: "Re-read Section N of the guide and correct your output to match it exactly."