import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Tests for z-order issues when dragging nested widgets under regular widgets.
/// 
/// Bug: When dragging a nested widget (like nested-1) UNDER a regular widget,
/// the regular widget incorrectly goes underneath instead of staying above.
/// 
/// Setup:
/// - Main grid with: regular (2x2 at 0,0), nested-1 (5x4 at 2,0)
/// - Dragging nested-1 to position (0,0) should push regular down, not swap/go under
void main() {
  group('Nested widget z-order during drag', () {
    testWidgets('dragging nested widget under regular item - regular should stay on top (push behavior)', (tester) async {
      late AutoGridController mainController;
      late AutoGridController subController;
      
      const double mainMargin = 8;
      const double subMargin = 4;

      mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
        ),
      );
      
      // Setup: regular item at (0,0), nested item at (2,0)
      mainController.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2);
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4);

      subController = AutoGridController(
        options: const AutoGridOptions(
          margin: subMargin,
          column: 5,
        ),
      );
      subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);

      Widget buildMainItem(String id) {
        if (id == 'regular') {
          return Container(
            color: Colors.orange.shade100,
            child: const Text('Regular Item'),
          );
        } else if (id == 'nested-1') {
          return Container(
            color: Colors.green.shade100,
            child: ClipRRect(
              child: ListenableBuilder(
                listenable: subController,
                builder: (context, _) {
                  return AutoGrid(
                    id: 'sub1',
                    controller: subController,
                    options: const AutoGridOptions(
                      margin: subMargin,
                      column: 5,
                    ),
                    children: subController.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: Container(
                          color: Colors.green.shade200,
                          child: Text(node.id),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          );
        }
        return Container(color: Colors.grey, child: Text(id));
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ListenableBuilder(
                listenable: mainController,
                builder: (context, _) {
                  return Container(
                    height: 400,
                    color: Colors.yellow.shade100,
                    child: AutoGrid(
                      id: 'main',
                      controller: mainController,
                      options: const AutoGridOptions(
                        column: 12,
                        margin: mainMargin,
                        minRow: 6,
                      ),
                      children: mainController.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: buildMainItem(node.id),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial positions
      final regularNode = mainController.getNode('regular')!;
      final nestedNode = mainController.getNode('nested-1')!;
      
      expect(regularNode.x, 0);
      expect(regularNode.y, 0);
      expect(nestedNode.x, 2);
      expect(nestedNode.y, 0);

      // Find the nested widget to drag (the entire nested grid container)
      final nestedItem = find.byWidgetPredicate(
        (w) => w is Container && 
            w.color == Colors.green.shade100,
      );
      expect(nestedItem, findsOneWidget);
      
      final nestedItemCenter = tester.getCenter(nestedItem);
      
      // Drag nested-1 LEFT to overlap with regular item position (0,0)
      // Target: position where nested-1 would overlap regular at (0,0)
      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      
      // Calculate target position - drag nested to x=0 (overlapping regular)
      final targetPosition = Offset(
        mainGridBox.left + mainMargin + 50, // Approximately x=0 in grid
        nestedItemCenter.dy,
      );

      // Perform the drag
      final gesture = await tester.startGesture(nestedItemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Move in increments to trigger collision detection
      final steps = 10;
      for (var i = 1; i <= steps; i++) {
        final progress = i / steps;
        final currentPos = Offset(
          nestedItemCenter.dx + (targetPosition.dx - nestedItemCenter.dx) * progress,
          nestedItemCenter.dy + (targetPosition.dy - nestedItemCenter.dy) * progress,
        );
        await gesture.moveTo(currentPos);
        await tester.pump(const Duration(milliseconds: 50));
        

      }
      
      await gesture.up();
      await tester.pumpAndSettle();

      // After dragging nested to overlap regular:
      // EXPECTED: regular item should be PUSHED DOWN (y increases), not swapped
      // BUG: regular goes underneath (y stays 0 or gets swapped incorrectly)
      
      final regularNodeAfter = mainController.getNode('regular')!;
      final nestedNodeAfter = mainController.getNode('nested-1')!;
      
      debugPrint('After drag:');
      debugPrint('  regular: (${regularNodeAfter.x}, ${regularNodeAfter.y})');
      debugPrint('  nested-1: (${nestedNodeAfter.x}, ${nestedNodeAfter.y})');
      
      // If nested moved to x=0, regular should have moved down
      if (nestedNodeAfter.x == 0) {
        // Regular should be pushed down (y should be >= nested height)
        expect(
          regularNodeAfter.y >= nestedNodeAfter.h || regularNodeAfter.x >= nestedNodeAfter.w,
          true,
          reason: 'Regular item should be pushed out of the way, not underneath. '
              'Regular at (${regularNodeAfter.x}, ${regularNodeAfter.y}), '
              'Nested at (${nestedNodeAfter.x}, ${nestedNodeAfter.y})',
        );
      }
    });

    testWidgets('verify collision resolution order - larger items should push smaller ones', (tester) async {
      late AutoGridController controller;
      
      controller = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
        ),
      );
      
      // Setup: small item at (0,0), large item at (4,0)
      controller.addWidget(id: 'small', x: 0, y: 0, w: 2, h: 2);
      controller.addWidget(id: 'large', x: 4, y: 0, w: 4, h: 4);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Container(
              height: 400,
              width: 600,
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  return AutoGrid(
                    id: 'test',
                    controller: controller,
                    options: const AutoGridOptions(
                      column: 12,
                      margin: 8,
                      minRow: 6,
                    ),
                    children: controller.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: Container(
                          color: node.id == 'small' ? Colors.red : Colors.blue,
                          child: Center(child: Text(node.id)),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find large item
      final largeItem = find.text('large');
      expect(largeItem, findsOneWidget);
      
      final largeCenter = tester.getCenter(largeItem);
      
      // Drag large item to position (0,0) to collide with small
      final testGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'test');
      final gridBox = tester.getRect(testGrid);
      
      final targetPos = Offset(gridBox.left + 50, gridBox.top + 50);
      
      final gesture = await tester.startGesture(largeCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      for (var i = 1; i <= 10; i++) {
        final progress = i / 10;
        await gesture.moveTo(Offset.lerp(largeCenter, targetPos, progress)!);
        await tester.pump(const Duration(milliseconds: 50));
      }
      
      await gesture.up();
      await tester.pumpAndSettle();

      final smallAfter = controller.getNode('small')!;
      final largeAfter = controller.getNode('large')!;
      
      debugPrint('After drag:');
      debugPrint('  small: (${smallAfter.x}, ${smallAfter.y})');
      debugPrint('  large: (${largeAfter.x}, ${largeAfter.y})');
      
      // Verify no overlap
      final overlap = !(smallAfter.x + smallAfter.w <= largeAfter.x ||
          largeAfter.x + largeAfter.w <= smallAfter.x ||
          smallAfter.y + smallAfter.h <= largeAfter.y ||
          largeAfter.y + largeAfter.h <= smallAfter.y);
      
      expect(overlap, false, reason: 'Items should not overlap after collision resolution');
    });
  });
}
