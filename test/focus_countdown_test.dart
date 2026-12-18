import 'package:first_test_app/utils/focus_countdown.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 1, 1);
  DateTime after(int ms) => start.add(Duration(milliseconds: ms));

  test('missed ticks catch up and completion is emitted only once', () {
    final timer = FocusCountdown(const Duration(minutes: 10))..start(start);
    expect(timer.refresh(after(419500)), isFalse);
    expect(timer.seconds, 181);
    expect(timer.refresh(after(700000)), isTrue);
    expect(timer.seconds, 0);
    expect(timer.running, isFalse);
    expect(timer.refresh(after(701000)), isFalse);
    expect(timer.pause(after(702000)), isFalse);
  });

  test('pausing preserves fractional time and ignores idle time', () {
    final timer = FocusCountdown(const Duration(seconds: 5))..start(start);
    expect(timer.pause(after(1500)), isFalse);
    expect(timer.refresh(after(20000)), isFalse);
    expect(timer.seconds, 4);
    timer.start(after(20000));
    expect(timer.refresh(after(23499)), isFalse);
    expect(timer.seconds, 1);
    expect(timer.refresh(after(23500)), isTrue);
  });

  test('reset discards a running deadline without a reward', () {
    final timer = FocusCountdown(const Duration(seconds: 5))..start(start);
    timer.reset(const Duration(seconds: 10));
    expect(timer.refresh(after(8000)), isFalse);
    expect(timer.seconds, 10);
    timer.start(after(8000));
    expect(timer.pause(after(18000)), isTrue);
    expect(timer.refresh(after(19000)), isFalse);
  });

  test('starting twice cannot extend a session or complete it twice', () {
    final timer = FocusCountdown(const Duration(minutes: 1))..start(start);
    timer.start(after(30000));
    expect(timer.refresh(after(59999)), isFalse);
    expect(timer.refresh(after(60000)), isTrue);
    timer.start(after(61000));
    expect(timer.refresh(after(120000)), isFalse);
    expect(timer.running, isFalse);
  });

  test('pause at expiry completes once and reset allows a new session', () {
    final timer = FocusCountdown(const Duration(minutes: 1))..start(start);
    expect(timer.pause(after(60000)), isTrue);
    expect(timer.pause(after(61000)), isFalse);
    timer.reset(const Duration(minutes: 1));
    timer.start(after(61000));
    expect(timer.refresh(after(120999)), isFalse);
    expect(timer.refresh(after(121000)), isTrue);
    expect(timer.refresh(after(122000)), isFalse);
  });
}
