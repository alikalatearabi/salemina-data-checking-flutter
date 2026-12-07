import 'package:salemina_data/services/api.dart';

enum Level { green, orange, red }

enum Nutrient { sugar, fat, salt, trans }

// [green up to, red above, red when one portion has more than] — grams per 100.
const _solid = {
  Nutrient.sugar: [5.0, 22.5, 27.0],
  Nutrient.fat: [3.0, 17.5, 21.0],
  Nutrient.salt: [0.3, 1.5, 1.8],
  Nutrient.trans: [0.5, 2.0, 2.0],
};
const _liquid = {
  Nutrient.sugar: [2.5, 11.25, 13.5],
  Nutrient.fat: [1.5, 8.75, 10.5],
  Nutrient.salt: [0.3, 0.75, 0.9],
  Nutrient.trans: [0.5, 2.0, 2.0],
};

double? parseNumber(String text) =>
    double.tryParse(toEnglishDigits(text).replaceAll(RegExp('[٫/]'), '.').trim());

/// Live preview of the colour the server will compute.
/// shortcut: ignores the server's milk-fat and cooking-oil exceptions, which need the product category.
Level? trafficLevel(Nutrient nutrient, double? value, double? per, {required bool liquid}) {
  if (value == null || per == null || per <= 0) return null;
  final band = (liquid ? _liquid : _solid)[nutrient]!;
  final per100 = value * 100 / per;
  if (per > (liquid ? 150 : 100) && value > band[2]) return Level.red;
  if (per100 > band[1]) return Level.red;
  return per100 > band[0] ? Level.orange : Level.green;
}
