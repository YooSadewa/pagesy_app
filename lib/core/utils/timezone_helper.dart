class DeviceTimezoneResolver {
  static const String defaultTimezone = 'Asia/Jakarta';

  static String currentTimezone() => resolve(DateTime.now());

  static String resolve(DateTime dateTime) {
    final rawName = dateTime.timeZoneName.trim();
    final upper = rawName.toUpperCase();

    const mappedNames = <String, String>{
      'WIB': 'Asia/Jakarta',
      'WEST INDONESIA TIME': 'Asia/Jakarta',
      'WESTERN INDONESIA TIME': 'Asia/Jakarta',
      'SE ASIA STANDARD TIME': 'Asia/Jakarta',
      'WITA': 'Asia/Makassar',
      'CENTRAL INDONESIA TIME': 'Asia/Makassar',
      'SINGAPORE STANDARD TIME': 'Asia/Singapore',
      'SGT': 'Asia/Singapore',
      'WIT': 'Asia/Jayapura',
      'EAST INDONESIA TIME': 'Asia/Jayapura',
      'EASTERN INDONESIA TIME': 'Asia/Jayapura',
      'TOKYO STANDARD TIME': 'Asia/Tokyo',
      'JST': 'Asia/Tokyo',
      'UTC': 'UTC',
      'GMT': 'UTC',
    };

    if (mappedNames.containsKey(upper)) {
      return mappedNames[upper]!;
    }

    if (rawName.contains('/') && rawName.split('/').length >= 2) {
      return rawName;
    }

    const offsetMinutesToIana = <int, String>{
      420: 'Asia/Jakarta',
      480: 'Asia/Makassar',
      540: 'Asia/Jayapura',
      0: 'UTC',
      60: 'Europe/Berlin',
      120: 'Europe/Athens',
      180: 'Europe/Moscow',
      240: 'Asia/Dubai',
      330: 'Asia/Kolkata',
      360: 'Asia/Dhaka',
      600: 'Australia/Sydney',
      -300: 'America/New_York',
      -360: 'America/Chicago',
      -420: 'America/Denver',
      -480: 'America/Los_Angeles',
    };

    return offsetMinutesToIana[dateTime.timeZoneOffset.inMinutes] ?? defaultTimezone;
  }

  static String formatGraphQLDateTime(DateTime dateTime) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dateTime.year}-${two(dateTime.month)}-${two(dateTime.day)} '
        '${two(dateTime.hour)}:${two(dateTime.minute)}:${two(dateTime.second)}';
  }
}
