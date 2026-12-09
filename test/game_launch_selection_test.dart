import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_launch.dart';

void main() {
  test('preflight is valid only for the captured bank, level and session', () {
    final controller = ControllerGameLaunch();
    const initial = (id: 'game', level: 1, bank: 'admin');
    GameLaunchSelection? current = initial;
    var active = true;
    bool Function() capture() => controller.capture(
      selection: initial,
      currentSelection: () => current,
      isSessionCurrent: () => active,
    );
    final launch = capture();
    expect(launch(), isTrue);
    current = (id: 'game', level: 1, bank: 'my');
    expect(launch(), isFalse);
    current = (id: 'game', level: 2, bank: 'admin');
    expect(launch(), isFalse);
    controller.selectionChanged();
    current = initial;
    expect(launch(), isFalse);
    final next = capture();
    expect(next(), isTrue);
    active = false;
    expect(next(), isFalse);
  });
}
