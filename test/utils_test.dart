// Utils tests ported from autogrid.js utils-spec.ts
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGridUtils', () {
    group('toBool', () {
      test('should return booleans', () {
        expect(AutoGridUtils.toBool(true), isTrue);
        expect(AutoGridUtils.toBool(false), isFalse);
      });

      test('should work with integers', () {
        expect(AutoGridUtils.toBool(1), isTrue);
        expect(AutoGridUtils.toBool(0), isFalse);
      });

      test('should work with strings', () {
        expect(AutoGridUtils.toBool(''), isFalse);
        expect(AutoGridUtils.toBool('0'), isFalse);
        expect(AutoGridUtils.toBool('no'), isFalse);
        expect(AutoGridUtils.toBool('false'), isFalse);
        expect(AutoGridUtils.toBool('yes'), isTrue);
        expect(AutoGridUtils.toBool('yadda'), isTrue);
      });
    });

    group('isIntercepted', () {
      final src = GridPosition(x: 3, y: 2, w: 3, h: 2);

      test('should intercept', () {
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 0, y: 0, w: 4, h: 3)), isTrue);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 0, y: 0, w: 40, h: 30)), isTrue);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 3, y: 2, w: 3, h: 2)), isTrue);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 5, y: 3, w: 3, h: 2)), isTrue);
      });

      test('should not intercept', () {
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 0, y: 0, w: 3, h: 2)), isFalse);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 0, y: 0, w: 13, h: 2)), isFalse);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 1, y: 4, w: 13, h: 2)), isFalse);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 0, y: 3, w: 3, h: 2)), isFalse);
        expect(AutoGridUtils.isIntercepted(src, GridPosition(x: 6, y: 3, w: 3, h: 2)), isFalse);
      });
    });

    group('parseHeight', () {
      test('should parse height value', () {
        expect(AutoGridUtils.parseHeight(12).h, equals(12));
        expect(AutoGridUtils.parseHeight(12).unit, equals('px'));

        expect(AutoGridUtils.parseHeight('12px').h, equals(12));
        expect(AutoGridUtils.parseHeight('12px').unit, equals('px'));

        expect(AutoGridUtils.parseHeight('12.3px').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3px').unit, equals('px'));

        expect(AutoGridUtils.parseHeight('12.3em').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3em').unit, equals('em'));

        expect(AutoGridUtils.parseHeight('12.3rem').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3rem').unit, equals('rem'));

        expect(AutoGridUtils.parseHeight('12.3vh').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3vh').unit, equals('vh'));

        expect(AutoGridUtils.parseHeight('12.3vw').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3vw').unit, equals('vw'));

        expect(AutoGridUtils.parseHeight('12.3%').h, equals(12.3));
        expect(AutoGridUtils.parseHeight('12.3%').unit, equals('%'));

        expect(AutoGridUtils.parseHeight('12.5cm').h, equals(12.5));
        expect(AutoGridUtils.parseHeight('12.5cm').unit, equals('cm'));

        expect(AutoGridUtils.parseHeight('12.5mm').h, equals(12.5));
        expect(AutoGridUtils.parseHeight('12.5mm').unit, equals('mm'));

        expect(AutoGridUtils.parseHeight('12.5').h, equals(12.5));
        expect(AutoGridUtils.parseHeight('12.5').unit, equals('px'));

        expect(() => AutoGridUtils.parseHeight('12.5 df'), throwsArgumentError);
      });

      test('should parse negative height value', () {
        expect(AutoGridUtils.parseHeight(-12).h, equals(-12));
        expect(AutoGridUtils.parseHeight(-12).unit, equals('px'));

        expect(AutoGridUtils.parseHeight('-12px').h, equals(-12));
        expect(AutoGridUtils.parseHeight('-12px').unit, equals('px'));

        expect(AutoGridUtils.parseHeight('-12.3px').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3em').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3rem').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3vh').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3vw').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3%').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3cm').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.3mm').h, equals(-12.3));
        expect(AutoGridUtils.parseHeight('-12.5').h, equals(-12.5));

        expect(() => AutoGridUtils.parseHeight('-12.5 df'), throwsArgumentError);
      });

      test('should handle auto and empty string', () {
        expect(AutoGridUtils.parseHeight('auto').h, equals(0));
        expect(AutoGridUtils.parseHeight('auto').unit, equals('px'));
        expect(AutoGridUtils.parseHeight('').h, equals(0));
        expect(AutoGridUtils.parseHeight('').unit, equals('px'));
      });
    });

    group('defaults', () {
      test('should assign missing field or undefined', () {
        var src = <String, dynamic>{};
        expect(src, equals({}));

        AutoGridUtils.defaults(src, {'x': 1, 'y': 2});
        expect(src, equals({'x': 1, 'y': 2}));

        AutoGridUtils.defaults(src, {'x': 10});
        expect(src, equals({'x': 1, 'y': 2}));

        src['w'] = null;
        AutoGridUtils.defaults(src, {'x': 10, 'w': 3});
        expect(src['w'], equals(3));

        src = {'x': 1, 'y': 2, 'sub': {'foo': 1, 'two': 2}};
        AutoGridUtils.defaults(src, {'x': 10, 'w': 3});
        expect(src['w'], equals(3));
        
        AutoGridUtils.defaults(src, {'sub': {'three': 3}});
        expect((src['sub'] as Map)['three'], equals(3));
      });
    });

    group('isTouching', () {
      test('should return true for touching rectangles', () {
        final a = GridPosition(x: 0, y: 0, w: 2, h: 2);
        final b = GridPosition(x: 2, y: 0, w: 2, h: 2);
        expect(AutoGridUtils.isTouching(a, b), isTrue);
      });

      test('should return true for corner touching', () {
        final a = GridPosition(x: 0, y: 0, w: 2, h: 2);
        final b = GridPosition(x: 2, y: 2, w: 2, h: 2);
        expect(AutoGridUtils.isTouching(a, b), isTrue);
      });

      test('should return false for non-touching rectangles', () {
        final a = GridPosition(x: 0, y: 0, w: 2, h: 2);
        final b = GridPosition(x: 3, y: 3, w: 2, h: 2);
        expect(AutoGridUtils.isTouching(a, b), isFalse);
      });
    });

    group('areaIntercept and area', () {
      test('should calculate overlapping area', () {
        final a = GridPosition(x: 0, y: 0, w: 3, h: 3);
        final b = GridPosition(x: 1, y: 1, w: 3, h: 3);
        expect(AutoGridUtils.areaIntercept(a, b), equals(4)); // 2x2 overlap
      });

      test('should return 0 for non-overlapping rectangles', () {
        final a = GridPosition(x: 0, y: 0, w: 2, h: 2);
        final b = GridPosition(x: 3, y: 3, w: 2, h: 2);
        expect(AutoGridUtils.areaIntercept(a, b), equals(0));
      });

      test('should calculate total area', () {
        final rect = GridPosition(x: 0, y: 0, w: 3, h: 4);
        expect(AutoGridUtils.area(rect), equals(12));
      });
    });

    group('sort', () {
      test('should sort nodes by position ascending', () {
        final nodes = [
          AutoGridNode(id: 'c', x: 2, y: 1, w: 1, h: 1),
          AutoGridNode(id: 'a', x: 1, y: 0, w: 1, h: 1),
          AutoGridNode(id: 'b', x: 0, y: 1, w: 1, h: 1),
        ];
        final sorted = AutoGridUtils.sort(nodes);
        expect(sorted[0].id, equals('a')); // y:0, x:1
        expect(sorted[1].id, equals('b')); // y:1, x:0
        expect(sorted[2].id, equals('c')); // y:1, x:2
      });

      test('should sort nodes by position descending', () {
        final nodes = [
          AutoGridNode(id: 'a', x: 1, y: 0, w: 1, h: 1),
          AutoGridNode(id: 'b', x: 0, y: 1, w: 1, h: 1),
          AutoGridNode(id: 'c', x: 2, y: 1, w: 1, h: 1),
        ];
        final sorted = AutoGridUtils.sort(nodes, dir: -1);
        expect(sorted[0].id, equals('c')); // y:1, x:2
        expect(sorted[1].id, equals('b')); // y:1, x:0
        expect(sorted[2].id, equals('a')); // y:0, x:1
      });
    });

    group('find', () {
      test('should find node by id', () {
        final nodes = [
          AutoGridNode(id: 'node1', x: 0),
          AutoGridNode(id: 'node2', x: 1),
          AutoGridNode(id: 'node3', x: 2),
        ];
        final found = AutoGridUtils.find(nodes, 'node2');
        expect(found?.x, equals(1));
      });

      test('should return null for non-existent id', () {
        final nodes = [AutoGridNode(id: 'node1')];
        final found = AutoGridUtils.find(nodes, 'node2');
        expect(found, isNull);
      });

      test('should return null for empty id', () {
        final nodes = [AutoGridNode(id: 'node1')];
        final found = AutoGridUtils.find(nodes, '');
        expect(found, isNull);
      });
    });

    group('toNumber', () {
      test('should convert string to number', () {
        expect(AutoGridUtils.toNumber('42'), equals(42));
      });

      test('should return null for null', () {
        expect(AutoGridUtils.toNumber(null), isNull);
      });

      test('should return null for empty string', () {
        expect(AutoGridUtils.toNumber(''), isNull);
      });
    });

    group('same', () {
      test('should return true for primitive equality', () {
        expect(AutoGridUtils.same(5, 5), isTrue);
        expect(AutoGridUtils.same('test', 'test'), isTrue);
        expect(AutoGridUtils.same(true, true), isTrue);
      });

      test('should return false for primitive inequality', () {
        expect(AutoGridUtils.same(5, 6), isFalse);
        expect(AutoGridUtils.same('test', 'other'), isFalse);
      });

      test('should return true for maps with same properties', () {
        expect(AutoGridUtils.same({'a': 1, 'b': 2}, {'a': 1, 'b': 2}), isTrue);
      });

      test('should return false for maps with different properties', () {
        expect(AutoGridUtils.same({'a': 1, 'b': 2}, {'a': 1, 'b': 3}), isFalse);
      });

      test('should return false for maps with different number of properties', () {
        expect(AutoGridUtils.same({'a': 1}, {'a': 1, 'b': 2}), isFalse);
      });
    });

    group('samePos', () {
      test('should return true for same positions', () {
        final a = GridPosition(x: 1, y: 2, w: 3, h: 4);
        final b = GridPosition(x: 1, y: 2, w: 3, h: 4);
        expect(AutoGridUtils.samePos(a, b), isTrue);
      });

      test('should return false for different positions', () {
        final a = GridPosition(x: 1, y: 2, w: 3, h: 4);
        final b = GridPosition(x: 1, y: 2, w: 3, h: 5);
        expect(AutoGridUtils.samePos(a, b), isFalse);
      });

      test('should return false for null', () {
        expect(AutoGridUtils.samePos(null, GridPosition(x: 1, y: 2, w: 1, h: 1)), isFalse);
        expect(AutoGridUtils.samePos(GridPosition(x: 1, y: 2, w: 1, h: 1), null), isFalse);
      });
    });

    group('sanitizeMinMax', () {
      test('should remove falsy min/max values', () {
        final node = AutoGridNode(id: 'test', minW: 0, minH: null, maxW: null, maxH: 5);
        AutoGridUtils.sanitizeMinMax(node);

        expect(node.minW, isNull);
        expect(node.minH, isNull);
        expect(node.maxW, isNull);
        expect(node.maxH, equals(5));
      });
    });

    group('swap', () {
      test('should swap object properties', () {
        final obj = {'a': 'first', 'b': 'second'};

        AutoGridUtils.swap(obj, 'a', 'b');

        expect(obj['a'], equals('second'));
        expect(obj['b'], equals('first'));
      });

      test('should handle null object gracefully', () {
        expect(() => AutoGridUtils.swap(null, 'a', 'b'), returnsNormally);
      });
    });

    group('canBeRotated', () {
      test('should return true for rotatable node', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 3);
        expect(AutoGridUtils.canBeRotated(node), isTrue);
      });

      test('should return false for square node', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 2);
        expect(AutoGridUtils.canBeRotated(node), isFalse);
      });

      test('should return false for locked node', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 3, locked: true);
        expect(AutoGridUtils.canBeRotated(node), isFalse);
      });

      test('should return false for no-resize node', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 3, noResize: true);
        expect(AutoGridUtils.canBeRotated(node), isFalse);
      });

      test('should return false for constrained width', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 3, minW: 2, maxW: 2);
        expect(AutoGridUtils.canBeRotated(node), isFalse);
      });

      test('should return false for constrained height', () {
        final node = AutoGridNode(id: 'test', w: 2, h: 3, minH: 3, maxH: 3);
        expect(AutoGridUtils.canBeRotated(node), isFalse);
      });

      test('should return false for null node', () {
        expect(AutoGridUtils.canBeRotated(null), isFalse);
      });
    });

    group('clampToGrid', () {
      test('should clamp position to grid boundaries', () {
        final pos = GridPosition(x: -1, y: 0, w: 15, h: 2);
        final clamped = AutoGridUtils.clampToGrid(pos: pos, column: 12);

        expect(clamped.x, equals(0));
        expect(clamped.w, equals(12));
      });

      test('should clamp y with maxRow', () {
        final pos = GridPosition(x: 0, y: 10, w: 2, h: 3);
        final clamped = AutoGridUtils.clampToGrid(pos: pos, column: 12, maxRow: 5);

        expect(clamped.h, equals(1)); // Clamped to fit
      });
    });

    group('applyConstraints', () {
      test('should apply min/max constraints', () {
        final pos = GridPosition(x: 0, y: 0, w: 1, h: 10);
        final constrained = AutoGridUtils.applyConstraints(
          pos: pos,
          minW: 2,
          maxH: 5,
        );

        expect(constrained.w, equals(2));
        expect(constrained.h, equals(5));
      });
    });

    group('isAreaEmpty', () {
      test('should return true for empty area', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2),
        ];
        final pos = GridPosition(x: 3, y: 0, w: 2, h: 2);
        expect(AutoGridUtils.isAreaEmpty(pos, nodes), isTrue);
      });

      test('should return false for occupied area', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2),
        ];
        final pos = GridPosition(x: 1, y: 1, w: 2, h: 2);
        expect(AutoGridUtils.isAreaEmpty(pos, nodes), isFalse);
      });

      test('should skip specified node', () {
        final node = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
        node.internalId = 1;
        final nodes = [node];
        final pos = GridPosition(x: 1, y: 1, w: 2, h: 2);
        expect(AutoGridUtils.isAreaEmpty(pos, nodes, skip: node), isTrue);
      });
    });

    group('findCollision', () {
      test('should find first colliding node', () {
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
        final node2 = AutoGridNode(id: 'n2', x: 3, y: 0, w: 2, h: 2);
        node1.internalId = 1;
        node2.internalId = 2;
        final nodes = [node1, node2];
        
        final pos = GridPosition(x: 1, y: 1, w: 2, h: 2);
        final collision = AutoGridUtils.findCollision(pos, nodes);
        expect(collision?.id, equals('n1'));
      });

      test('should return null for no collision', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2)..internalId = 1,
        ];
        final pos = GridPosition(x: 5, y: 5, w: 2, h: 2);
        expect(AutoGridUtils.findCollision(pos, nodes), isNull);
      });
    });

    group('findAllCollisions', () {
      test('should find all colliding nodes', () {
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 3, h: 3)..internalId = 1;
        final node2 = AutoGridNode(id: 'n2', x: 2, y: 2, w: 3, h: 3)..internalId = 2;
        final nodes = [node1, node2];
        
        final pos = GridPosition(x: 1, y: 1, w: 3, h: 3);
        final collisions = AutoGridUtils.findAllCollisions(pos, nodes);
        expect(collisions.length, equals(2));
      });
    });

    group('findEmptyPosition', () {
      test('should find first empty position', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 1)..internalId = 1,
        ];
        
        final pos = AutoGridUtils.findEmptyPosition(
          w: 2,
          h: 1,
          column: 4,
          nodes: nodes,
        );
        
        expect(pos, isNotNull);
        expect(pos!.x, equals(2));
        expect(pos.y, equals(0));
      });

      test('should return null when maxRow exceeded', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 4, h: 2)..internalId = 1,
        ];
        
        final pos = AutoGridUtils.findEmptyPosition(
          w: 4,
          h: 1,
          column: 4,
          nodes: nodes,
          maxRow: 2,
        );
        
        expect(pos, isNull);
      });
    });

    group('getRowCount', () {
      test('should calculate row count', () {
        final nodes = [
          AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2),
          AutoGridNode(id: 'n2', x: 0, y: 3, w: 2, h: 3),
        ];
        
        expect(AutoGridUtils.getRowCount(nodes), equals(6));
      });

      test('should return 0 for empty list', () {
        expect(AutoGridUtils.getRowCount([]), equals(0));
      });
    });

    group('clone and cloneDeep', () {
      test('should shallow clone map', () {
        final original = {'a': 1, 'b': {'c': 2}};
        final cloned = AutoGridUtils.clone(original);
        
        expect(cloned['a'], equals(1));
        cloned['a'] = 10;
        expect(original['a'], equals(1)); // Unchanged
        
        // Shallow clone shares nested objects
        (cloned['b'] as Map)['c'] = 20;
        expect((original['b'] as Map)['c'], equals(20)); // Changed
      });

      test('should deep clone map', () {
        final original = {'a': 1, 'b': {'c': 2}};
        final cloned = AutoGridUtils.cloneDeep(original);
        
        expect(cloned['a'], equals(1));
        cloned['a'] = 10;
        expect(original['a'], equals(1)); // Unchanged
        
        // Deep clone doesn't share nested objects
        (cloned['b'] as Map)['c'] = 20;
        expect((original['b'] as Map)['c'], equals(2)); // Unchanged
      });

      test('should skip __ keys in cloneDeep', () {
        final original = {'a': 1, '__skip': {'b': 2}};
        final cloned = AutoGridUtils.cloneDeep(original);
        
        // __skip is shared, not deep cloned
        (cloned['__skip'] as Map)['b'] = 20;
        expect((original['__skip'] as Map)['b'], equals(20)); // Changed (shared)
      });
    });
  });
}
