import 'package:intl/intl.dart';

/// Formats [bytes] as a short, human-readable size, e.g. `2.4 MB`.
String formatBytes(int bytes, String locale) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  final pattern = unit == 0 || value >= 100 ? '0' : '0.#';
  return '${NumberFormat(pattern, locale).format(value)} ${units[unit]}';
}

/// Short label for a MIME type, e.g. `PDF`, `JPEG`, `TXT`.
String typeLabel(String mimeType, String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot > 0 && dot < fileName.length - 1) {
    return fileName.substring(dot + 1).toUpperCase();
  }
  final slash = mimeType.indexOf('/');
  return (slash >= 0 ? mimeType.substring(slash + 1) : mimeType).toUpperCase();
}
