import 'package:flutter_test/flutter_test.dart';
import 'package:sample_app/core/widgets/app_status.dart';
import 'package:sample_app/core/utils/appointment_utils.dart';
import 'package:sample_app/core/utils/date_time_utils.dart';

void main() {
  group('AppStatus', () {
    test('maps resolved to Completed', () {
      final status = AppStatus.fromRaw('resolved');
      expect(status.label, 'Completed');
    });

    test('maps permanent_failure_manual_review to Needs review', () {
      final status = AppStatus.fromRaw('permanent_failure_manual_review');
      expect(status.label, 'Needs review');
    });

    test('humanizes unknown status', () {
      final status = AppStatus.fromRaw('waiting_for_counselor');
      expect(status.label, 'Waiting For Counselor');
    });
  });

  group('appointment date helper', () {
    test('parses UTC input and converts it to local time', () {
      final parsed = parseApiDateTime('2026-05-10T10:30:00Z');
      expect(parsed, DateTime.parse('2026-05-10T10:30:00Z').toLocal());
    });
  });

  group('appointment grouping', () {
    final now = DateTime(2026, 5, 10, 12);

    test('Upcoming is sorted soonest first', () {
      final appointments = [
        {'status': 'confirmed', 'requested_time': '2026-05-10T15:00:00'},
        {'status': 'pending', 'requested_time': '2026-05-10T13:00:00'},
      ];
      final upcoming = groupUpcomingAppointments(appointments, now);
      expect(upcoming.first['requested_time'], '2026-05-10T13:00:00');
    });

    test('Past is sorted most recent first and includes cancelled', () {
      final appointments = [
        {'status': 'cancelled', 'requested_time': '2026-05-09T15:00:00'},
        {'status': 'resolved', 'requested_time': '2026-05-10T09:00:00'},
      ];
      final past = groupPastAppointments(appointments, now);
      expect(past.first['status'], 'resolved');
    });
  });

  test('duplicate booking detects non-cancelled matching time', () {
    final appointments = [
      {'status': 'confirmed', 'requested_time': '2026-05-10T14:30:00'},
      {'status': 'cancelled', 'requested_time': '2026-05-11T14:30:00'},
    ];

    expect(
      hasDuplicateBooking(appointments, DateTime(2026, 5, 10, 14, 30)),
      isTrue,
    );
    expect(
      hasDuplicateBooking(appointments, DateTime(2026, 5, 11, 14, 30)),
      isFalse,
    );
  });
}
