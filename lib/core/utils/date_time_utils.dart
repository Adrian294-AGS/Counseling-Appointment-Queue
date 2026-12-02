import 'package:intl/intl.dart';

DateTime parseApiDateTime(String value) => DateTime.parse(value).toLocal();

String formatAppointmentDateTime(String value) {
  return DateFormat('MMM dd, yyyy – hh:mm a').format(parseApiDateTime(value));
}

String formatAppointmentDateTimeValue(DateTime value) {
  return DateFormat('MMM dd, yyyy – hh:mm a').format(value.toLocal());
}

String formatAuditDateTime(String value) {
  return DateFormat('MMM dd, yyyy – hh:mm a').format(parseApiDateTime(value));
}

String formatChartDate(String value) {
  return DateFormat('MM/dd').format(parseApiDateTime(value));
}
