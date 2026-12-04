import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  test('login and registration keep the existing email prefill behavior', () {
    final auth = ControllerAuth();
    final view = ModelAuthView(auth);
    addTearDown(() {
      view.dispose();
      auth.dispose();
    });
    expect(view.getRegisterEmail(), '');
    view.goToRegister('first@example.test', accountType: 'vendor');
    expect(view.currentPage, AuthPage.register);
    expect(view.registrationAccountType, 'vendor');
    expect(view.getRegisterEmail(), 'first@example.test');
    view.goBackToLogin('second@example.test');
    expect(view.currentPage, AuthPage.login);
    view.goToRegister(null);
    expect(view.getRegisterEmail(), 'second@example.test');
  });
}
