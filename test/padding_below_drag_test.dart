import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/src/core/engine.dart';
import 'package:autogrid/src/core/types.dart';

/// Test that empty padding row is created below a dragged node.
///
/// When a node with h=1 is moving at y=1, getRow() should return 3:
/// - Row 0: empty (node moved from here)
/// - Row 1: the moving node
/// - Row 2: padding (empty space below)
void main() {
  group('Padding below drag', () {
    test('getRow() includes padding row when node is moving', () {
      final engine = AutoGridEngine(column: 2, float: false);

      // Add a node at (0, 0) with size 2x1
      final node = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 1);
      engine.addNode(node);

      // Initial state: row count should be 1 (just row 0)
      expect(engine.getRow(), 1);

      // Simulate dragging: mark node as moving and move to y=1
      engine.beginUpdate(node);
      node.moving = true;
      node.y = 1;

      // With padding fix: should be 3 (rows 0, 1, 2 where row 2 is padding)
      // Row count = movingNode.y + movingNode.h + 1 = 1 + 1 + 1 = 3
      expect(engine.getRow(), 3, reason: 'Should include padding row below moving node');

      // End drag
      node.moving = false;
      engine.endUpdate();

      // After drag ends, node packs to top (float=false), row count = 1
      expect(node.y, 0, reason: 'Node should pack to top after drag');
      expect(engine.getRow(), 1);
    });

    test('getRow() padding works for taller nodes', () {
      final engine = AutoGridEngine(column: 2, float: false);

      // Node with h=2
      final node = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
      engine.addNode(node);

      expect(engine.getRow(), 2);

      // Move to y=1 while dragging
      engine.beginUpdate(node);
      node.moving = true;
      node.y = 1;

      // Should be y + h + 1 = 1 + 2 + 1 = 4
      expect(engine.getRow(), 4, reason: 'Padding row for h=2 node at y=1');

      node.moving = false;
      engine.endUpdate();
    });

    test('multiple nodes - padding only for moving node', () {
      final engine = AutoGridEngine(column: 2, float: false);

      // Two nodes stacked
      final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 1);
      final node2 = AutoGridNode(id: 'n2', x: 0, y: 1, w: 2, h: 1);
      engine.addNode(node1);
      engine.addNode(node2);

      expect(engine.getRow(), 2);

      // Drag node1 to y=2
      engine.beginUpdate(node1);
      node1.moving = true;
      node1.y = 2;

      // Moving node at y=2 with h=1 -> padding at row 3 -> getRow() = 4
      // node2 is at y=1, bottom=2
      // So max is moving node's requirement: 2 + 1 + 1 = 4
      expect(engine.getRow(), 4, reason: 'Padding row extends beyond static nodes');

      node1.moving = false;
      engine.endUpdate();
    });
  });
}
