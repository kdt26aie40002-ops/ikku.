import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/core/utils/date_format.dart';

void main() {
  group('次に発動できるまでの時間（n時間n分）', () {
    test('1時間以上は「n時間n分」', () {
      expect(formatWaitTime(const Duration(hours: 3)), '3時間0分');
      expect(formatWaitTime(const Duration(hours: 2, minutes: 35)), '2時間35分');
      expect(formatWaitTime(const Duration(hours: 1)), '1時間0分');
    });

    test('1時間未満は「n分」', () {
      expect(formatWaitTime(const Duration(minutes: 59)), '59分');
      expect(formatWaitTime(const Duration(minutes: 1)), '1分');
    });

    test('端数は分に切り上げる（待ち時間が残っているあいだは0分にしない）', () {
      expect(
        formatWaitTime(const Duration(hours: 2, minutes: 59, seconds: 1)),
        '3時間0分',
      );
      expect(formatWaitTime(const Duration(minutes: 59, seconds: 30)), '1時間0分');
      expect(formatWaitTime(const Duration(seconds: 1)), '1分');
    });

    test('待ち時間が終わっていれば0分', () {
      expect(formatWaitTime(Duration.zero), '0分');
      expect(formatWaitTime(const Duration(seconds: -5)), '0分');
    });
  });
}
