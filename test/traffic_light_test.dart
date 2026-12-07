import 'package:flutter_test/flutter_test.dart';
import 'package:salemina_data/ui/traffic_light.dart';

void main() {
  test('same bands as the server', () {
    Level? level(double v, {double per = 100, bool liquid = false}) =>
        trafficLevel(Nutrient.sugar, v, per, liquid: liquid);
    expect(level(5), Level.green);
    expect(level(6), Level.orange);
    expect(level(23), Level.red);
    expect(level(12, liquid: true), Level.red);
    expect(level(30, per: 200), Level.red); // 15 per 100, but one portion is too much
    expect(level(5, per: 0), null);
    expect(parseNumber('۲٫۵'), 2.5);
  });
}
