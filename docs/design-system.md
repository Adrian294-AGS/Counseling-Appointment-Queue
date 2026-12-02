# Design System

## Theme tokens

- The light theme is defined in `lib/core/theme/app_theme.dart`.
- `AppColors` is a `ThemeExtension` in `lib/core/theme/app_colors.dart`.
- Semantic tokens: `success`, `warning`, `info`, `danger`, and `neutral`.
- Each semantic token has a `foreground` and `softBackground` pair.
- `textSecondary`, `border`, `surface`, and `canvas` provide shared neutral surfaces and text.
- Use `AppRadius` for radius values: small `8`, medium `14`, large `20`, pill `999`.
- Use `AppSpacing` for spacing: `xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 24, `xxl` 32.

## Usage rules

- Feature screens must not use raw `Color(0x...)`, `Colors.grey/red/green/orange/blue`, or per-card `BorderRadius.circular(18)`.
- Use theme text styles rather than fixed font sizes.
- Use `ElevatedButton`, `OutlinedButton`, `TextButton`, and `IconButton` theme styles instead of overriding colors or backgrounds.
- Status, action, and chart colors should come from `AppColors` semantic tokens.
- Cards use the global card theme and `AppRadius.large`.

## Shared widgets

- `StatusBadge` / `AppStatus`: raw appointment-status to label, semantic color, and icon mapping.
- `AppointmentCard`: shared student, counselor, and staff appointment presentation.
- `LiveIndicator`: polling health indicator with a 15-second tooltip.
- `AppPageScaffold` / `PageContainer`: consistent app bar and centered list width.
- `AppEmptyState` / `AppErrorState`: shared no-data and retry presentation.

## Shared utilities

- `formatAppointmentDateTime` and `formatAuditDateTime` parse API timestamps and display local time.
- `groupUpcomingAppointments`, `groupPastAppointments`, and `hasDuplicateBooking` provide testable appointment behavior.
- `nextFullHour` returns a full-hour local-time default for requests.

## Open integration gaps

- Server-side duplicate prevention is required; the Flutter check only prevents visible same-time repeats.
- The backend assignment endpoint uses counselor ID `3` as a placeholder. A counselor picker and existing counselor list endpoint are required.
- The backend accepts `requestedTime` as ISO8601. The UTC vs local contract for display and storage remains to be confirmed with its API documentation.
