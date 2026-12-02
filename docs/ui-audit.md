# UI Audit

This audit is read-only and documents the issues found across `lib/features`, `lib/core`, and the existing role screens.

| Screen/widget | Issue | Severity | Fix |
|---|---|---|---|
| All appointment cards | Status color logic is duplicated; student omits `resolved`, causing gray/dim cards | High | Add shared `AppStatus`/`StatusBadge` mapping and shared `AppointmentCard` |
| Student/Counselor/Staff/Analytics/Audit | Hard-coded indigo, green, red, blue, ink, canvas and white app-bar colors override theme | High | Move all colors to `ThemeData` and `ThemeExtension<AppColors>` |
| Student/Counselor/Staff/Analytics/Audit | Secondary text uses `Colors.grey`; contrast is too low | High | Use `textSecondary` token |
| Appointment cards | Card icon uses status color, including neutral cancelled/resolved/unknown states | Medium | Use category icon in neutral primary color; status is conveyed only by badge |
| Student/Counselor/Staff | Status text is raw or incorrectly 10px; staff Pending is hard-coded red | High | Use shared `StatusBadge` labels and 12px soft semantic colors |
| Student/Counselor/Staff | 15-second polling sets loading true and replaces lists with spinners | High | Add `silent` fetch mode, preserve existing data, spinner only for first/manual loads |
| Student/Counselor/Staff | Live indicator is static green and does not reflect fetch failures | Medium | Add `LiveIndicator` with healthy/dim failure state |
| Student/Counselor/Staff | Appointment lists are not grouped or consistently sorted | High | Group student Upcoming/Past; sort roles consistently |
| All appointment screens and audit | Appointment date formatting is duplicated and audit parsing does not `.toLocal()` | High | Add shared date/time helper |
| Request dialog | `requestedTime` is now + 1 day with the current clock minute | High | Default to next full hour |
| Student request provider | `requestedTime.toIso8601String()` is sent without backend contract verification | Medium | Inspect backend contract; currently keep ISO8601 and document open UTC/local question |
| Student/Counselor/Staff cards | Duplicate calendar/event icons and 18px card radius | Medium | Share one category icon and theme 20px card shape |
| Student | Raw `last_error` is shown | Medium | Student-friendly note only; raw error remains counselor/staff |
| Counselor/Staff | Raw `last_error` is labeled inconsistently | Medium | Use consistent "Last error" copy |
| Counselor and Staff | Blue hard-coded notes box | Medium | Use `AppColors.info` soft background |
| Student/Counselor/Staff | Snackbars use raw red/green/orange background colors | Medium | Use theme snackBarTheme and semantic tokens |
| Student | No RefreshIndicator | Medium | Add same pull-to-refresh behavior as other role screens |
| Student | Cancel has confirmation; staff cancel does not | High | Use shared confirmation dialog behavior |
| Staff | Own `setState` queue/loading/error state bypasses Riverpod notifier pattern | High | Create StaffAppointmentNotifier/provider |
| Staff | Cards have no bottom margin | Low | Use shared card's bottom margin |
| Staff | Assign Counselor always posts counselorId 3 | High | Preserve behavior; add TODO and functional-gap documentation; no invented picker |
| Student/Counselor/Staff/Analytics/Audit | Wide screens stretch edge to edge | Medium | Add centered `PageContainer` maxWidth 800 |
| Counselor/Staff | 5-6 app-bar actions crowd Logout beside Refresh | High | PopupMenu for Accounts/Analytics/Audit; refresh remains visible; separate destructive logout confirmation |
| Login | Hard-coded brand/secondary colors and 28px font | Medium | Use theme seed/secondary/headline styles |
| Login | Password field lacks Enter submission | Medium | Add `onFieldSubmitted` |
| Login | Nested redundant `const` on CircularProgressIndicator | Low | Remove redundant const |
| Register/Account/Analytics/Audit | Not all pages use app scaffold/container/theme patterns | Medium | Apply shared scaffold/container and states |
| Analytics/Audit | Inline red error/empty states and hard-coded chart colors/shapes | Medium | Use shared states/tokens; keep chart features unchanged |
| Router | No router-level UI changes needed for routes/auth | Low | Preserve routes and role redirects unchanged |
| Backend create | No duplicate booking check found in create route/model | High | Add server-side uniqueness check outside this Flutter repo; client check is preventive only |
| Backend requestedTime | Route validates ISO8601 and stores a string; no timezone transformation documented in the inspected route | Medium | Confirm UTC vs local contract; Flutter currently sends ISO8601 |
| All feature screens | Fixed spacing/radius/font overrides drift from app theme | Medium | Add spacing/radius constants and replace ad hoc values |
| All icon-only controls | Some controls rely on icons without explicit Semantics | Medium | Preserve tooltips and wrap icon-only controls with semantic labels |
| Student FAB | FAB covers last list item | High | Add 88px list bottom padding |
| Student | Request action only FAB | Medium | Use header action on wide screens and FAB only on narrow widths |
| Student | Duplicate appointments are not prevented client-side | High | Block exact non-cancelled same date/time before POST |
| Counselor card | Resolve action is limited to confirmed/rescheduled | Medium | Preserve existing terminal-state behavior |
| Accounts | Fixed 22px radius and 28px padding deviate from shared scale | Medium | Replace with theme/radius/spacing tokens |
| Auth register/account | Success/error feedback lacks consistent semantic presentation | Medium | Use themed snackbars/dialog tokens |

## Additional notes
- The backend is reachable in this workspace under `backend/`; the Flutter request contract uses `/api/appointments` and sends `requestedTime` as ISO8601.
- The backend create route has validation and no duplicate check in the inspected implementation.
