// ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
//
// Copyright © dev-cetera.com & contributors.
//
// The use of this source code is governed by an MIT-style license described in
// the LICENSE file located in this project's root directory.
//
// See: https://opensource.org/license/mit
//
// ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓

import 'dart:ui' show VoidCallback;

import 'package:df_pod/df_pod.dart';
import 'package:df_safer_dart/df_safer_dart.dart' show None, Option, Some;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pod creation and getValue', () {
    test('stores initial value', () {
      final pod = Pod<int>(42);
      expect(pod.getValue(), 42);
    });

    test('set updates value', () {
      final pod = Pod<String>('hello');
      pod.set('world');
      expect(pod.getValue(), 'world');
    });

    test('update transforms current value', () {
      final pod = Pod<int>(10);
      pod.update((old) => old + 5);
      expect(pod.getValue(), 15);
    });
  });

  group('Equality short-circuit — notification matrix', () {
    test('int: same value does NOT notify', () {
      final pod = Pod<int>(1);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(1); // same value
      expect(notifyCount, 0);

      pod.set(2); // different value
      expect(notifyCount, 1);
    });

    test('String: same value does NOT notify', () {
      final pod = Pod<String>('abc');
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set('abc');
      expect(notifyCount, 0);

      pod.set('def');
      expect(notifyCount, 1);
    });

    test('bool: same value does NOT notify', () {
      final pod = Pod<bool>(true);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(true);
      expect(notifyCount, 0);

      pod.set(false);
      expect(notifyCount, 1);
    });

    test('double: same value does NOT notify', () {
      final pod = Pod<double>(3.14);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(3.14);
      expect(notifyCount, 0);

      pod.set(2.71);
      expect(notifyCount, 1);
    });

    test('List: same-content list DOES notify (identity, not equality)', () {
      final pod = Pod<List<int>>([1, 2, 3]);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      // A different List instance with the same content — should still notify
      // because List is not Comparable/Equatable.
      pod.set([1, 2, 3]);
      expect(notifyCount, 1);
    });

    test('Map: same-content map DOES notify', () {
      final pod = Pod<Map<String, int>>({'a': 1});
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set({'a': 1});
      expect(notifyCount, 1);
    });

    test('enum: same value does NOT notify', () {
      final pod = Pod<_TestEnum>(_TestEnum.a);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(_TestEnum.a);
      expect(notifyCount, 0);

      pod.set(_TestEnum.b);
      expect(notifyCount, 1);
    });
  });

  group('Listener lifecycle', () {
    test('addStrongRefListener receives notifications', () {
      final pod = Pod<int>(0);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(1);
      pod.set(2);
      pod.set(3);
      expect(notifyCount, 3);
    });

    test('removeListener stops notifications', () {
      final pod = Pod<int>(0);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.set(1);
      expect(notifyCount, 1);

      pod.removeListener(listener);
      pod.set(2);
      expect(notifyCount, 1); // no further notifications
    });

    test('multiple listeners all receive notifications', () {
      final pod = Pod<int>(0);
      var countA = 0;
      var countB = 0;
      late final VoidCallback listenerA = () => countA++;
      late final VoidCallback listenerB = () => countB++;
      pod.addStrongRefListener(strongRefListener: listenerA);
      pod.addStrongRefListener(strongRefListener: listenerB);

      pod.set(1);
      expect(countA, 1);
      expect(countB, 1);
    });

    test('removing one listener does not affect the other', () {
      final pod = Pod<int>(0);
      var countA = 0;
      var countB = 0;
      late final VoidCallback listenerA = () => countA++;
      late final VoidCallback listenerB = () => countB++;
      pod.addStrongRefListener(strongRefListener: listenerA);
      pod.addStrongRefListener(strongRefListener: listenerB);

      pod.removeListener(listenerA);
      pod.set(1);
      expect(countA, 0);
      expect(countB, 1);
    });
  });

  group('Dispose', () {
    test('dispose prevents further set calls from notifying', () {
      final pod = Pod<int>(0);
      var notifyCount = 0;
      late final VoidCallback listener = () => notifyCount++;
      pod.addStrongRefListener(strongRefListener: listener);

      pod.dispose();

      // After dispose, the pod is in a broken state; set may throw or
      // silently do nothing. We just verify no listener fires.
      try {
        pod.set(1);
      } catch (_) {
        // Expected — some implementations throw after dispose.
      }
      expect(notifyCount, 0);
    });

    test('removeListener is safe to call after dispose', () {
      final pod = Pod<int>(0);
      late final VoidCallback listener = () {};
      pod.addStrongRefListener(strongRefListener: listener);

      pod.dispose();
      // Should not throw.
      pod.removeListener(listener);
    });
  });

  group('Re-entrant listener removal — _compactListeners counter', () {
    test(
      'addSingleExecutionListener removes inside notify without RangeError',
      () {
        final pod = Pod<int>(0);
        var fired = 0;
        pod.addSingleExecutionListener(() {
          fired++;
        });
        pod.set(1);
        expect(fired, 1);
        // Second notify must not throw RangeError from a desynced
        // _reentrantlyRemovedListeners counter.
        pod.set(2);
        expect(fired, 1);
      },
    );

    test('many single-execution listeners across many notifies', () {
      final pod = Pod<int>(0);
      var fired = 0;
      for (var i = 0; i < 50; i++) {
        pod.addSingleExecutionListener(() => fired++);
      }
      // Each notify peels off another tranche; previous notifies' counter
      // bookkeeping must not poison the next compaction pass.
      for (var i = 1; i <= 20; i++) {
        pod.set(i);
      }
      expect(fired, 50);
    });
  });

  group('ReducerPod — initial value', () {
    test('reducer returning None at construction does not throw', () {
      final source = Pod<int>(0);
      final reducerCallCount = <int>[];
      final reducer = ReducerPod<int>(
        responder: () => [Some(source)],
        reducer: (values) {
          reducerCallCount.add(0);
          // Initial call returns None; subsequent calls return Some.
          if (reducerCallCount.length == 1) return const None();
          return Some(source.getValue() * 10);
        },
      );

      // Construction should not throw despite the initial None.
      // First Some-returning fire must not throw LateInitializationError on
      // the `value != newValue` comparison inside _set.
      source.set(1);
      expect(reducer.getValue(), 10);
      source.set(2);
      expect(reducer.getValue(), 20);
    });
  });

  group('ChildPod (map)', () {
    test('derives value from parent', () {
      final parent = Pod<int>(5);
      final child = parent.map((v) => 'value=$v');
      expect(child.getValue(), 'value=5');
    });
  });
}

enum _TestEnum { a, b, c }
