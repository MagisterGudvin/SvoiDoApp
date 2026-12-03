import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/features/synchronization/domain/entity_state.dart';

void main() {
  test('Every permutation and repeated delivery converges field by field', () {
    const deleteA = (device: 'A', seq: 2);
    const deleteB = (device: 'B', seq: 2);
    final events = <void Function(EntityState)>[
      (s) => s.patch(
        (device: 'A', seq: 1, clock: 1),
        {'title': 'A', 'note': 'keep'},
      ),
      (s) => s.patch((device: 'B', seq: 1, clock: 1), {'title': 'B'}),
      (s) => s.delete(deleteA),
      (s) => s.delete(deleteB),
      (s) => s.restore([deleteA]),
    ];
    var count = 0;
    void deliver(List<int> order, Set<int> remaining) {
      if (remaining.isNotEmpty) {
        for (final next in remaining) {
          deliver([...order, next], remaining.difference({next}));
        }
        return;
      }
      final state = EntityState();
      for (final i in [...order, ...order.reversed]) {
        events[i](state);
      }
      expect(state['title'], 'B');
      expect(state['note'], 'keep');
      expect(state.isDeleted, isTrue);
      state.restore([deleteB]);
      expect(state.isDeleted, isFalse);
      count++;
    }

    deliver([], {0, 1, 2, 3, 4});
    expect(count, 120);
  });
}
