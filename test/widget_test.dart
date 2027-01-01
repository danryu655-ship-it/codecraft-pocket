import 'package:flutter_test/flutter_test.dart';
import 'package:codecraft_pocket/data.dart';

void main() {
  test('6 track terpisah, materi cukup tiap track', () {
    expect(tracks.length, 6);
    for (final t in tracks) {
      expect(t.lessons.length, greaterThanOrEqualTo(8), reason: t.name);
      expect(t.bugs.length, greaterThanOrEqualTo(4), reason: t.name);
      expect(t.cards.length, greaterThanOrEqualTo(10), reason: t.name);
      for (final l in t.lessons) {
        expect(l.options.length, 4);
        expect(l.answer, inInclusiveRange(0, 3));
        expect(l.practiceSteps, isNotEmpty);
      }
      for (final b in t.bugs) {
        expect(b.answer, inInclusiveRange(0, b.options.length - 1));
      }
    }
    final ids = tracks.map((t) => t.id).toSet();
    expect(ids.length, 6);
  });
}
