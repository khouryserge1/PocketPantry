import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pantry/core.dart';

void main() {
  final today = DateTime(2026, 12, 2);
  Food food(String name, int day) => Food(
        id: '$name$day',
        name: name,
        expiry: dateString(DateTime(2026, 12, day)),
        extra: '1',
      );
  test('ID example', () {
    final r = Rules.fromId('202312345');
    expect(r.threshold, 2);
    expect(r.byExpiry, true);
    expect(r.extra, 1);
  });
  for (final t in [2, 3, 4, 5, 6]) {
    test('Status boundaries threshold $t', () {
      expect(status(-1, t), 'Expired');
      expect(status(0, t), 'Soon');
      expect(status(t, t), 'Soon');
      expect(status(t + 1, t), 'OK');
    });
  }
  test('Expiry sorting and name tie break', () {
    final items = [food('Z', 3), food('B', 2), food('A', 2)];
    expect(
      sortedFoods(items, const Rules(2, true, 0), today).map((f) => f.name),
      ['A', 'B', 'Z'],
    );
  });
  test('Name sorting and expiry tie break', () {
    final items = [food('B', 2), food('A', 4), food('A', 3)];
    expect(
      sortedFoods(items, const Rules(2, false, 0), today).map((f) => f.expiry),
      ['2026-12-03', '2026-12-04', '2026-12-02'],
    );
  });
  test('Calendar days ignore hours', () {
    expect(daysLeft(DateTime(2026, 12, 3, 0), DateTime(2026, 12, 2, 23)), 1);
  });
  test('Extra field validation', () {
    expect(validateExtra('-1', 0), isNotNull);
    expect(validateExtra('0', 0), isNull);
    expect(validateExtra('Fridge', 1), isNull);
    expect(validateExtra('Shelf', 1), isNotNull);
    expect(validateExtra('2.5', 2), isNotNull);
    expect(validateExtra('2', 2), isNull);
  });
  test('JSON persistence round trip', () {
    final f = food('Milk', 3);
    expect(Food.fromJson(f.toJson()).toJson(), f.toJson());
  });
}
