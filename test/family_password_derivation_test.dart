import 'package:flutter_test/flutter_test.dart';

import 'support/family_password_derivation_fixture.dart';

void main() {
  test(
    'handbook derivation matches the existing format and yields to the UI',
    verifyFamilyPasswordDerivation,
  );
}
