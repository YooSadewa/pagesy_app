import 'package:flutter_test/flutter_test.dart';
import 'package:pagesy_frontend/core/utils/timezone_helper.dart';

void main() {
  test('DeviceTimezoneResolver resolves UTC, current timezone, and GraphQL DateTime format', () {
    expect(
      DeviceTimezoneResolver.resolve(DateTime.utc(2026, 12, 16, 12, 0)),
      'UTC',
    );
    expect(DeviceTimezoneResolver.currentTimezone(), isNotEmpty);
    expect(
      DeviceTimezoneResolver.formatGraphQLDateTime(
        DateTime(2026, 12, 16, 9, 5, 3),
      ),
      '2026-12-16 09:05:03',
    );
  });
}
