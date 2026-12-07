import 'package:flutter_test/flutter_test.dart';
import 'package:where_did_i_park/utils.dart';

void main() {
  test('distance formatting', () {
    expect(fmtDistance(42.4), '42 m');
    expect(fmtDistance(1530), '1.5 km');
    expect(fmtDistance(25300), '25 km');
  });

  test('cardinal directions', () {
    expect(cardinal(0), 'north');
    expect(cardinal(-90), 'west');
    expect(cardinal(135), 'south-east');
  });

  test('durations', () {
    expect(fmtSpan(const Duration(minutes: 75)), '1 h 15 m');
    expect(fmtAgo(const Duration(seconds: 20)), 'just now');
  });
}
