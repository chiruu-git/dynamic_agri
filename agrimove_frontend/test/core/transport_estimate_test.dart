import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/transport_estimate.dart';

void main() {
  test('converts cargo units to tonnes', () {
    expect(quantityInTonnes('500', 'KG'), 0.5);
    expect(quantityInTonnes('5', 'QUINTAL'), 0.5);
    expect(quantityInTonnes('2.5', 'TONNE'), 2.5);
    expect(quantityInTonnes('1', 'KG'), 0.001);
    expect(quantityInTonnes('0', 'KG'), isNull);
    expect(quantityInTonnes('NaN', 'TONNE'), isNull);
    expect(quantityInTonnes('1001', 'TONNE'), isNull);
  });

  test('formats travel duration', () {
    expect(formatTravelDuration(61), '2 min');
    expect(formatTravelDuration(3600), '1 h');
    expect(formatTravelDuration(4905), '1 h 22 min');
  });
}
