import 'package:flutter_test/flutter_test.dart';
import 'package:salemina_data/services/api.dart';

void main() {
  test('Persian and Arabic digits become English', () {
    expect(toEnglishDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    expect(toEnglishDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
  });
}
