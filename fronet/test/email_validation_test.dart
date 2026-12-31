import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/utils/email_validator.dart';

void main() {
  test('accepts the local workshop domain and long valid TLDs', () {
    expect(isValidEmail('taller@tramaviva.local'), isTrue);
    expect(isValidEmail('artesana@example.technology'), isTrue);
  });

  test('rejects malformed email addresses', () {
    expect(isValidEmail('taller@'), isFalse);
    expect(isValidEmail('taller tramaviva.local'), isFalse);
  });
}
