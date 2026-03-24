// lib/utils/date_formatter.dart
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class DateFormatter {
  static bool _initialized = false;
  static late DateFormat _fullFormat;
  static late DateFormat _shortFormat;
  static late DateFormat _timeFormat;

  /// ✅ Initialiser une seule fois
  static Future<void> initialize() async {
    if (_initialized) return;
    
    try {
      await initializeDateFormatting('fr_FR', null);
      _fullFormat = DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR');
      _shortFormat = DateFormat('dd/MM/yyyy', 'fr_FR');
      _timeFormat = DateFormat('HH:mm', 'fr_FR');
      _initialized = true;
    } catch (e) {
      // Fallback
      _fullFormat = DateFormat('dd MMM yyyy HH:mm');
      _shortFormat = DateFormat('dd/MM/yyyy');
      _timeFormat = DateFormat('HH:mm');
      _initialized = true;
    }
  }

  static String formatFull(DateTime date) {
    if (!_initialized) {
      return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}";
    }
    try {
      return _fullFormat.format(date);
    } catch (e) {
      return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}";
    }
  }

  static String formatShort(DateTime date) {
    if (!_initialized) {
      return "${date.day}/${date.month}/${date.year}";
    }
    try {
      return _shortFormat.format(date);
    } catch (e) {
      return "${date.day}/${date.month}/${date.year}";
    }
  }

  static String formatTime(DateTime date) {
    if (!_initialized) {
      return "${date.hour}:${date.minute}";
    }
    try {
      return _timeFormat.format(date);
    } catch (e) {
      return "${date.hour}:${date.minute}";
    }
  }
}