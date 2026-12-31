import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/utils/price_formatter.dart';

void main() {
  test('formats Colombian pesos without decimal places', () {
    expect(formatCop(89000), '\$89.000');
  });
}
