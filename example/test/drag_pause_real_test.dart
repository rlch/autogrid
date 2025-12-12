// Test that reproduces the drag pause (hover delay) bug
// Expected: dragging from parent to nested grid should WAIT for dragPause before entering
// Actual: enters immediately with no delay

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('dragPause bug reproduction', () {
    testWidgets('dragging from parent to nested should NOT enter immediately', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );

      // Add a draggable item to main grid (outside nested area)
      mainController.addWidget(id: 'drag-me', x: 8, y: 0, w: 2, h: 2);

      // Track if nested grid received the item
      bool nestedReceivedItem = false;
      int enterCount = 0;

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
                  cellHeight: 50,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                children: [
                  // Nested grid container (takes up left half)
                  AutoGridItem(
                    id: 'nested-container',
                    x: 0,
                    y: 0,
                    w: 6,
                    h: 6,
                    child: Container(
                      color: Colors.green.shade100,
                      child: AutoGrid(
                        id: 'nested',
                        controller: nestedController,
                        options: const AutoGridOptions(
                          column: 4,
                          margin: 4,
                          cellHeight: 40,
                          dragPause: Duration(seconds: 2), // 2 SECOND delay!
                        ),
                        acceptExternalDrag: true,
                        acceptWidgets: true,
                        onExternalDrop: (data, node) {
                          debugPrint('NESTED onExternalDrop: ${data.id}');
                          nestedReceivedItem = true;
                          return Container(
                            color: Colors.blue,
                            child: Text('Dropped: ${data.id}'),
                          );
                        },
                        onItemMoved: (node) {
                          debugPrint('NESTED onItemMoved: ${node.id}');
                          enterCount++;
                        },
                        children: const [],
                      ),
                    ),
                  ),
                  // The item we'll drag
                  AutoGridItem.fromNode(
                    node: mainController.getNode('drag-me')!,
                    child: Container(
                      color: Colors.orange,
                      child: const Center(child: Text('DRAG ME')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find the item to drag
      final dragItem = find.text('DRAG ME');
      expect(dragItem, findsOneWidget);

      final dragItemCenter = tester.getCenter(dragItem);
      debugPrint('Drag item center: $dragItemCenter');

      // Target: center of nested grid area
      const nestedCenter = Offset(200, 150);
      debugPrint('Nested center target: $nestedCenter');

      // Start dragging
      final gesture = await tester.startGesture(dragItemCenter);
      await tester.pump(const Duration(milliseconds: 50));

      // Move to nested grid
      await gesture.moveTo(nestedCenter);
      await tester.pump(const Duration(milliseconds: 100));

      // BUG CHECK: At this point (100ms), with a 2 SECOND delay,
      // the item should NOT have entered the nested grid yet!
      
      // Check if there's a placeholder/node in nested grid's engine
      final nestedNodes = nestedController.nodes;
      debugPrint('Nested nodes after 100ms: ${nestedNodes.length}');
      debugPrint('Nested nodes: ${nestedNodes.map((n) => n.id).toList()}');
      
      // The bug: if nestedNodes.length > 0, the item entered immediately (no delay)
      expect(
        nestedNodes.length,
        equals(0),
        reason: 'Item should NOT enter nested grid before 2 second delay! '
            'Found ${nestedNodes.length} nodes in nested grid.',
      );

      // Wait only 500ms (still less than 2 second delay)
      await tester.pump(const Duration(milliseconds: 500));
      
      debugPrint('Nested nodes after 600ms total: ${nestedController.nodes.length}');
      expect(
        nestedController.nodes.length,
        equals(0),
        reason: 'Item should still NOT be in nested grid (only 600ms passed, need 2000ms)',
      );

      // Cancel drag - move back to main grid area and drop
      await gesture.moveTo(const Offset(600, 300));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();

      // Item should have stayed in main grid
      expect(nestedReceivedItem, isFalse, reason: 'Nested grid should not have received the item');
      expect(mainController.nodes.length, equals(2), reason: 'Main grid should still have 2 items');

      mainController.dispose();
      nestedController.dispose();
    });

    testWidgets('verify nested grid IS reachable after delay', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );

      mainController.addWidget(id: 'drag-me', x: 8, y: 0, w: 2, h: 2);

      bool nestedReceivedItem = false;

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
                  cellHeight: 50,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                children: [
                  AutoGridItem(
                    id: 'nested-container',
                    x: 0,
                    y: 0,
                    w: 6,
                    h: 6,
                    child: Container(
                      color: Colors.green.shade100,
                      child: AutoGrid(
                        id: 'nested',
                        controller: nestedController,
                        options: const AutoGridOptions(
                          column: 4,
                          margin: 4,
                          cellHeight: 40,
                          dragPause: Duration(milliseconds: 200), // Short delay for this test
                        ),
                        acceptExternalDrag: true,
                        acceptWidgets: true,
                        onExternalDrop: (data, node) {
                          debugPrint('NESTED DROP: ${data.id}');
                          nestedReceivedItem = true;
                          return Container(color: Colors.blue, child: Text(data.id));
                        },
                        children: const [],
                      ),
                    ),
                  ),
                  AutoGridItem.fromNode(
                    node: mainController.getNode('drag-me')!,
                    child: Container(
                      color: Colors.orange,
                      child: const Center(child: Text('DRAG ME')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final dragItemCenter = tester.getCenter(find.text('DRAG ME'));
      const nestedCenter = Offset(200, 150);

      // Start dragging
      final gesture = await tester.startGesture(dragItemCenter);
      await tester.pump(const Duration(milliseconds: 50));

      // Move to nested grid
      await gesture.moveTo(nestedCenter);
      await tester.pump(const Duration(milliseconds: 50));

      // Wait LONGER than the delay (200ms)
      await tester.pump(const Duration(milliseconds: 300));

      // Now drop
      await gesture.up();
      await tester.pumpAndSettle();

      // After waiting for the delay, the item SHOULD have entered nested grid
      expect(nestedReceivedItem, isTrue, reason: 'Item should enter nested grid after delay');

      mainController.dispose();
      nestedController.dispose();
    });
  });
}
