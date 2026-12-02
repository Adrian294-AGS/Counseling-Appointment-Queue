List<Map<String, dynamic>> groupUpcomingAppointments(
  List<Map<String, dynamic>> appointments,
  DateTime now,
) {
  final activeStatuses = {'pending', 'confirmed', 'rescheduled'};
  final upcoming =
      appointments.where((appointment) {
        final status = (appointment['status'] as String?)?.toLowerCase();
        final rawTime = appointment['requested_time'] as String?;
        if (rawTime == null || status == null) return false;
        final time = DateTime.tryParse(rawTime)?.toLocal();
        return activeStatuses.contains(status) &&
            time != null &&
            !time.isBefore(now);
      }).toList()..sort((a, b) {
        final aTime = DateTime.parse(a['requested_time'] as String).toLocal();
        final bTime = DateTime.parse(b['requested_time'] as String).toLocal();
        return aTime.compareTo(bTime);
      });
  return upcoming;
}

List<Map<String, dynamic>> groupPastAppointments(
  List<Map<String, dynamic>> appointments,
  DateTime now,
) {
  final activeStatuses = {'pending', 'confirmed', 'rescheduled'};
  final past =
      appointments.where((appointment) {
        final status = (appointment['status'] as String?)?.toLowerCase();
        final rawTime = appointment['requested_time'] as String?;
        if (rawTime == null || status == null) return false;
        final time = DateTime.tryParse(rawTime)?.toLocal();
        return time != null &&
            (!activeStatuses.contains(status) || time.isBefore(now));
      }).toList()..sort((a, b) {
        final aTime = DateTime.parse(a['requested_time'] as String).toLocal();
        final bTime = DateTime.parse(b['requested_time'] as String).toLocal();
        return bTime.compareTo(aTime);
      });
  return past;
}

bool hasDuplicateBooking(
  List<Map<String, dynamic>> appointments,
  DateTime requestedTime,
) {
  final target = requestedTime.toLocal();
  for (final appointment in appointments) {
    final status = (appointment['status'] as String?)?.toLowerCase();
    if (status == null || status == 'cancelled') continue;
    final rawTime = appointment['requested_time'] as String?;
    if (rawTime == null) continue;
    final existing = DateTime.tryParse(rawTime)?.toLocal();
    if (existing != null &&
        existing.year == target.year &&
        existing.month == target.month &&
        existing.day == target.day &&
        existing.hour == target.hour &&
        existing.minute == target.minute) {
      return true;
    }
  }
  return false;
}

DateTime nextFullHour([DateTime? from]) {
  final base = (from ?? DateTime.now()).toLocal();
  final next = base.add(const Duration(hours: 1));
  return DateTime(next.year, next.month, next.day, next.hour);
}
