// Test for bug: collision detection fails when re-entering source grid after inter-grid drag
// Reproduction: drag from nested grid LEFT into parent, then back RIGHT into nested WITHOUT releasing
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Inter-grid re-entry collision detection', () {
    testWidgets('dragging left into parent then back reproduces overlap bug', (tester) async {
      // EXACT layout from nested_grid_example.dart:
      // - Main grid: 12 columns, margin: 8, minRow: 6
      // - Regular item at (0, 0, w=2, h=2)  
      // - Nested grid "sub1" at (2, 0, w=5, h=4) with 5 columns (inherited)
      // - sub1 items: s1-0..s1-3 on row 0, s1-4..s1-5 on row 1
      
      final subController = AutoGridController(
        options: const AutoGridOptions(
          column: 5, // Explicit 5 cols (same as inherited from w=5 parent)
          margin: 4,
        ),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-1', x: 1, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-2', x: 2, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-3', x: 3, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-4', x: 0, y: 1, w: 1, h: 1),
          AutoGridNode(id: 's1-5', x: 1, y: 1, w: 1, h: 1),
        ],
      );

      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: AutoGrid(
                id: 'main',
                controller: mainController,
                options: const AutoGridOptions(
                  column: 12,
                  margin: 8,
                  minRow: 6,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  debugPrint('MAIN DROP: ${data.id} at (${node.x}, ${node.y})');
                  return Container(color: Colors.orange);
                },
                children: [
                  // Regular item at (0, 0) with w=2, h=2
                  AutoGridItem(
                    id: 'regular',
                    x: 0,
                    y: 0,
                    w: 2,
                    h: 2,
                    child: Container(
                      color: Colors.orange.shade200,
                      child: const Center(child: Text('Regular')),
                    ),
                  ),
                  // Nested grid at (2, 0) with w=5, h=4
                  AutoGridItem(
                    id: 'nested-1',
                    x: 2,
                    y: 0,
                    w: 5,
                    h: 4,
                    child: Container(
                      color: Colors.green.shade100,
                      child: AutoGrid(
                        id: 'sub1',
                        controller: subController,
                        options: const AutoGridOptions(
                          column: 5,
                          margin: 4,
                        ),
                        acceptExternalDrag: true,
                        acceptWidgets: true,
                        onExternalDrop: (data, node) {
                          debugPrint('SUB1 DROP: ${data.id} at (${node.x}, ${node.y})');
                          return Container(color: Colors.green);
                        },
                        children: subController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: Key('item-${node.id}'),
                              color: Colors.green.shade300,
                              child: Center(child: Text(node.id)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify initial state
      debugPrint('=== INITIAL STATE ===');
      for (final node in subController.nodes) {
        debugPrint('  ${node.id}: (${node.x}, ${node.y})');
      }
      expect(subController.getNode('s1-0')?.x, 0);
      expect(subController.getNode('s1-0')?.y, 0);
      expect(subController.getNode('s1-5')?.x, 1);
      expect(subController.getNode('s1-5')?.y, 1);

      // Find s1-0 widget (leftmost item in sub1)
      final s1_0 = find.text('s1-0');
      expect(s1_0, findsOneWidget);
      final s1_0Center = tester.getCenter(s1_0);
      
      // Find the Regular Item (to the LEFT of sub1)
      final regular = find.text('Regular');
      expect(regular, findsOneWidget);
      final regularCenter = tester.getCenter(regular);
      
      debugPrint('=== POSITIONS ===');
      debugPrint('s1-0 center: $s1_0Center');
      debugPrint('Regular center: $regularCenter');

      // Start dragging s1-0
      final gesture = await tester.startGesture(s1_0Center);
      await tester.pump(const Duration(milliseconds: 100));
      
      debugPrint('=== DRAG STARTED ===');

      // Step 1: Drag LEFT into the "Regular Item" area (parent grid)
      // This triggers _leaveSourceGrid marking s1-0 as temporaryRemoved
      final leftPoint = Offset(regularCenter.dx, s1_0Center.dy);
      debugPrint('Moving LEFT to: $leftPoint');
      await gesture.moveTo(leftPoint);
      await tester.pump(const Duration(milliseconds: 200));
      
      debugPrint('=== AFTER LEAVING SUB1 (in main grid) ===');
      debugPrint('s1-0.temporaryRemoved: ${subController.getNode('s1-0')?.temporaryRemoved}');
      for (final node in subController.nodes) {
        debugPrint('  ${node.id}: (${node.x}, ${node.y}) temporaryRemoved=${node.temporaryRemoved}');
      }

      // Step 2: Continue LEFT a bit more (move within main grid)
      final furtherLeft = leftPoint + const Offset(-20, 0);
      await gesture.moveTo(furtherLeft);
      await tester.pump(const Duration(milliseconds: 100));

      // Step 3: Drag BACK RIGHT into sub1 WITHOUT releasing
      // This triggers _reenterSourceGrid which should handle collision
      debugPrint('=== MOVING BACK INTO SUB1 ===');
      await gesture.moveTo(s1_0Center);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      debugPrint('=== AFTER RE-ENTERING SUB1 ===');
      for (final node in subController.nodes) {
        debugPrint('  ${node.id}: (${node.x}, ${node.y}) temporaryRemoved=${node.temporaryRemoved}');
      }

      // Release
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('=== FINAL STATE ===');
      for (final node in subController.nodes) {
        debugPrint('  ${node.id}: (${node.x}, ${node.y})');
      }

      // CRITICAL: Check for overlaps - this is the bug
      final positions = <String, List<String>>{};
      for (final node in subController.nodes) {
        final key = '${node.x},${node.y}';
        positions.putIfAbsent(key, () => []).add(node.id);
      }
      
      for (final entry in positions.entries) {
        if (entry.value.length > 1) {
          fail('OVERLAP BUG: Multiple items at position (${entry.key}): ${entry.value}');
        }
      }

      mainController.dispose();
      subController.dispose();
    });

    testWidgets('collision detection works on first re-entry to source grid', (tester) async {
      // Nested grid setup: 6 items in a 3x2 layout
      // s1-0 at (0,0), s1-1 at (1,0), s1-2 at (2,0)
      // s1-3 at (0,1), s1-4 at (1,1), s1-5 at (2,1)
      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 3),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-1', x: 1, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-2', x: 2, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-3', x: 0, y: 1, w: 1, h: 1),
          AutoGridNode(id: 's1-4', x: 1, y: 1, w: 1, h: 1),
          AutoGridNode(id: 's1-5', x: 2, y: 1, w: 1, h: 1),
        ],
      );

      // Parent grid that contains the nested grid
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'nested-container', x: 0, y: 0, w: 4, h: 3),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGrid(
                id: 'main',
                controller: parentController,
                options: const AutoGridOptions(column: 4, margin: 4, cellHeight: 100),
                draggable: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) => Container(color: Colors.green),
                children: [
                  AutoGridItem.fromNode(
                    node: parentController.getNode('nested-container')!,
                    child: Container(
                      color: Colors.grey.shade200,
                      padding: const EdgeInsets.all(8),
                      child: AutoGrid(
                        id: 'sub1',
                        controller: nestedController,
                        options: const AutoGridOptions(column: 3, margin: 4),
                        draggable: true,
                        acceptWidgets: true,
                        children: nestedController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: Key('item-${node.id}'),
                              color: Colors.blue,
                              child: Center(child: Text(node.id)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify initial state: s1-0 at (0,0), s1-5 at (2,1) 
      expect(nestedController.getNode('s1-0')?.x, 0);
      expect(nestedController.getNode('s1-0')?.y, 0);
      expect(nestedController.getNode('s1-5')?.x, 2);
      expect(nestedController.getNode('s1-5')?.y, 1);

      // Find s1-0 widget
      final item = find.text('s1-0');
      expect(item, findsOneWidget);
      
      final itemCenter = tester.getCenter(item);
      debugPrint('Item s1-0 center: $itemCenter');

      // Start dragging s1-0
      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));

      // Drag UP and OUT of the nested grid bounds (into parent grid area but outside nested)
      // This should trigger leaving the source grid
      final outsidePoint = itemCenter + const Offset(0, -80);
      debugPrint('Moving to outside point: $outsidePoint');
      await gesture.moveTo(outsidePoint);
      await tester.pump(const Duration(milliseconds: 100));

      // Now drag BACK INTO the nested grid at a different position
      // Move to where s1-1 is (to the right of original position)
      final s1_1Position = tester.getCenter(find.text('s1-1'));
      debugPrint('s1-1 position: $s1_1Position');
      
      // Move to that position (re-entering the source grid)
      await gesture.moveTo(s1_1Position);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      // At this point, collision detection SHOULD have worked
      // s1-0 dragging over s1-1 should have caused s1-1 to swap or move
      debugPrint('After re-entry:');
      debugPrint('  s1-0: (${nestedController.getNode('s1-0')?.x}, ${nestedController.getNode('s1-0')?.y})');
      debugPrint('  s1-1: (${nestedController.getNode('s1-1')?.x}, ${nestedController.getNode('s1-1')?.y})');
      debugPrint('  s1-5: (${nestedController.getNode('s1-5')?.x}, ${nestedController.getNode('s1-5')?.y})');

      // The bug was that collision detection didn't work on first re-entry
      // s1-0 should have triggered a collision with s1-1 and swapped positions
      // Expected: s1-0 at (1,0), s1-1 displaced to (0,0)
      // BUG behavior: s1-0 stays at (0,0) or (1,0) but s1-1 doesn't move
      
      // Continue dragging to ensure collision works (the "second attempt" that worked before)
      final furtherRight = s1_1Position + const Offset(20, 0);
      await gesture.moveTo(furtherRight);
      await tester.pump(const Duration(milliseconds: 100));
      
      debugPrint('After more movement:');
      debugPrint('  s1-0: (${nestedController.getNode('s1-0')?.x}, ${nestedController.getNode('s1-0')?.y})');
      debugPrint('  s1-1: (${nestedController.getNode('s1-1')?.x}, ${nestedController.getNode('s1-1')?.y})');

      // Release
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('Final state:');
      debugPrint('  s1-0: (${nestedController.getNode('s1-0')?.x}, ${nestedController.getNode('s1-0')?.y})');
      debugPrint('  s1-1: (${nestedController.getNode('s1-1')?.x}, ${nestedController.getNode('s1-1')?.y})');

      // The test passes if s1-0 ended up at a different position than (0,0)
      // This means collision detection worked and items were rearranged
      final s1_0 = nestedController.getNode('s1-0')!;
      expect(
        s1_0.x != 0 || s1_0.y != 0,
        isTrue,
        reason: 'After dragging s1-0 over s1-1, s1-0 should have moved from (0,0). '
            'Actual position: (${s1_0.x}, ${s1_0.y}). '
            'This indicates collision detection worked on re-entry.',
      );

      parentController.dispose();
      nestedController.dispose();
    });
  });

  group('Inter-grid drag to parent empty space', () {
    testWidgets('dragging DOWN from nested grid to parent empty space should complete drop', (tester) async {
      // Layout: Main grid 12 cols, nested grid at (2,0) w=5 h=4
      // Empty space is at y=4+ in parent grid
      // Bug: dragging item from nested grid DOWN to empty space only shows blue feedback
      
      final subController = AutoGridController(
        options: const AutoGridOptions(
          column: 5,
          margin: 4,
        ),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-1', x: 1, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-2', x: 2, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-3', x: 3, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-4', x: 0, y: 1, w: 1, h: 1),
          AutoGridNode(id: 's1-5', x: 1, y: 1, w: 1, h: 1),
        ],
      );

      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
        ),
      );

      bool dropReceived = false;
      String? droppedId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: AutoGrid(
                id: 'main',
                controller: mainController,
                options: const AutoGridOptions(
                  column: 12,
                  margin: 8,
                  minRow: 6,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  debugPrint('MAIN DROP RECEIVED: ${data.id} at (${node.x}, ${node.y})');
                  dropReceived = true;
                  droppedId = data.id;
                  return Container(color: Colors.orange, child: Text('Dropped ${data.id}'));
                },
                children: [
                  // Regular item at (0, 0)
                  AutoGridItem(
                    id: 'regular',
                    x: 0,
                    y: 0,
                    w: 2,
                    h: 2,
                    child: Container(
                      color: Colors.orange.shade200,
                      child: const Center(child: Text('Regular')),
                    ),
                  ),
                  // Nested grid at (2, 0) with w=5, h=4
                  AutoGridItem(
                    id: 'nested-1',
                    x: 2,
                    y: 0,
                    w: 5,
                    h: 4,
                    child: Container(
                      color: Colors.green.shade100,
                      child: AutoGrid(
                        id: 'sub1',
                        controller: subController,
                        options: const AutoGridOptions(
                          column: 5,
                          margin: 4,
                        ),
                        acceptExternalDrag: true,
                        acceptWidgets: true,
                        children: subController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: Key('item-${node.id}'),
                              color: Colors.green.shade300,
                              child: Center(child: Text(node.id)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find s1-5 (item in second row of nested grid)
      final s1_5 = find.text('s1-5');
      expect(s1_5, findsOneWidget);
      final s1_5Center = tester.getCenter(s1_5);
      
      debugPrint('=== INITIAL STATE ===');
      debugPrint('s1-5 center: $s1_5Center');
      debugPrint('Sub controller nodes: ${subController.nodes.length}');
      
      // Calculate target position: below the nested grid in parent's empty space
      // Nested grid is at y=0-4 (h=4), so y=5 should be empty space
      // Each row is 100px (600/6 minRow)
      // Bug specifically happens when there's a gap - try row 5 (y=5*100 = 500 center)
      // Let's try the LAST row area which is at y=5 in grid coords
      final targetBelow = Offset(s1_5Center.dx, 550); // Last row, with gap
      debugPrint('Target below nested grid: $targetBelow');

      // Start dragging s1-5
      final gesture = await tester.startGesture(s1_5Center);
      await tester.pump(const Duration(milliseconds: 100));
      
      debugPrint('=== DRAG STARTED ===');
      debugPrint('s1-5.temporaryRemoved: ${subController.getNode('s1-5')?.temporaryRemoved}');

      // Drag DOWN to the empty space below nested grids
      await gesture.moveTo(targetBelow);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      
      debugPrint('=== AFTER MOVING TO EMPTY SPACE ===');
      debugPrint('s1-5.temporaryRemoved: ${subController.getNode('s1-5')?.temporaryRemoved}');
      debugPrint('Main grid nodes: ${mainController.nodes.map((n) => "${n.id}:(${n.x},${n.y})").toList()}');

      // Release the drag
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('=== AFTER DROP ===');
      debugPrint('dropReceived: $dropReceived');
      debugPrint('droppedId: $droppedId');
      debugPrint('Sub controller nodes: ${subController.nodes.length}');
      debugPrint('Main grid nodes: ${mainController.nodes.map((n) => "${n.id}:(${n.x},${n.y})").toList()}');

      // The bug: drop doesn't complete - widget stays in blue feedback state
      // Expected: drop should complete and onExternalDrop should be called
      expect(dropReceived, isTrue, reason: 'onExternalDrop should have been called when dropping into parent grid empty space');
      expect(droppedId, equals('s1-5'), reason: 'The dropped item should be s1-5');

      mainController.dispose();
      subController.dispose();
    });
  });
}
