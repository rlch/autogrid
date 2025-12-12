import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGridEngine', () {
    test('creates with default options', () {
      final engine = AutoGridEngine();
      expect(engine.column, 12);
      expect(engine.maxRow, 0);
      expect(engine.float, false);
      expect(engine.nodes, isEmpty);
    });

    test('adds node to grid', () {
      final engine = AutoGridEngine();
      final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
      
      engine.addNode(node);
      
      expect(engine.nodes.length, 1);
      expect(engine.nodes.first.id, 'test');
    });

    test('removes node from grid', () {
      final engine = AutoGridEngine();
      final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
      
      engine.addNode(node);
      engine.removeNode(node);
      
      expect(engine.nodes, isEmpty);
    });

    test('auto-positions node', () {
      final engine = AutoGridEngine(column: 4);
      
      final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 1);
      final node2 = AutoGridNode(id: 'n2', w: 2, h: 1, autoPosition: true);
      
      engine.addNode(node1);
      engine.addNode(node2);
      
      expect(node2.x, 2);
      expect(node2.y, 0);
    });

    test('handles collision by pushing existing node down', () {
      final engine = AutoGridEngine(column: 4);
      
      final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
      final node2 = AutoGridNode(id: 'n2', x: 0, y: 0, w: 2, h: 1);
      
      engine.addNode(node1);
      engine.addNode(node2);
      
      // In autogrid.js, when you add a new node that collides with an existing node,
      // the EXISTING node gets pushed down (unless it's locked)
      // So node1 should be pushed below node2
      expect(node1.y, greaterThanOrEqualTo(1));
    });

    test('calculates row count', () {
      final engine = AutoGridEngine();
      
      engine.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2));
      engine.addNode(AutoGridNode(id: 'n2', x: 0, y: 2, w: 2, h: 3));
      
      expect(engine.getRow(), 5);
    });
  });

  group('AutoGridUtils', () {
    test('detects intersection', () {
      final a = GridPosition(x: 0, y: 0, w: 2, h: 2);
      final b = GridPosition(x: 1, y: 1, w: 2, h: 2);
      final c = GridPosition(x: 3, y: 0, w: 2, h: 2);
      
      expect(AutoGridUtils.isIntercepted(a, b), true);
      expect(AutoGridUtils.isIntercepted(a, c), false);
    });

    test('calculates area intercept', () {
      final a = GridPosition(x: 0, y: 0, w: 3, h: 3);
      final b = GridPosition(x: 1, y: 1, w: 3, h: 3);
      
      expect(AutoGridUtils.areaIntercept(a, b), 4); // 2x2 overlap
    });

    test('clamps to grid', () {
      final pos = GridPosition(x: -1, y: 0, w: 15, h: 2);
      final clamped = AutoGridUtils.clampToGrid(pos: pos, column: 12);
      
      expect(clamped.x, 0);
      expect(clamped.w, 12);
    });

    test('sorts nodes by position', () {
      final nodes = [
        AutoGridNode(id: 'c', x: 2, y: 2, w: 1, h: 1),
        AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        AutoGridNode(id: 'b', x: 1, y: 1, w: 1, h: 1),
      ];
      
      final sorted = AutoGridUtils.sort(nodes);
      
      expect(sorted[0].id, 'a');
      expect(sorted[1].id, 'b');
      expect(sorted[2].id, 'c');
    });
  });

  group('AutoGridNode', () {
    test('creates with default values', () {
      final node = AutoGridNode(id: 'test');
      
      expect(node.x, 0);
      expect(node.y, 0);
      expect(node.w, 1);
      expect(node.h, 1);
      expect(node.locked, false);
    });

    test('copies with new values', () {
      final node = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
      final copy = node.copyWith(x: 5, w: 6);
      
      expect(copy.id, 'test');
      expect(copy.x, 5);
      expect(copy.y, 2);
      expect(copy.w, 6);
      expect(copy.h, 4);
    });

    test('creates snapshot', () {
      final node = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
      final snapshot = node.toSnapshot();
      
      expect(snapshot.id, 'test');
      expect(snapshot.x, 1);
      expect(snapshot.y, 2);
    });
  });
}
