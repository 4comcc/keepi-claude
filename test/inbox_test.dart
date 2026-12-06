import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/inbox_logic.dart';
import 'package:quick_keep/models.dart';

Item it(String id, String content, DateTime at) =>
    Item(id: id, type: ItemType.text, content: content, createdAt: at);

void main() {
  final now = DateTime(2026, 12, 10, 12);

  test('drops expired and already-saved inbox items', () {
    final inbox = [
      it('a', 'fresh', now.subtract(const Duration(days: 1))),
      it('b', 'old', now.subtract(const Duration(days: 8))),
      it('c', 'saved meanwhile', now.subtract(const Duration(hours: 2))),
    ];
    final saved = [it('x', 'saved meanwhile', now)];
    final keep = inboxKeep(inbox, saved, now, 7);
    expect(keep.map((e) => e.id), ['a']);
  });

  test('days left counts down and never shows 0', () {
    expect(inboxDaysLeft(it('a', 't', now), now, 7), 7);
    expect(
        inboxDaysLeft(it('a', 't', now.subtract(const Duration(days: 3, hours: 1))), now, 7),
        4);
    expect(
        inboxDaysLeft(it('a', 't', now.subtract(const Duration(days: 6, hours: 23))), now, 7),
        1);
  });
}
