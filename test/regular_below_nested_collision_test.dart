import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Test for bug: dragging regular item below nested grid works initially,
/// but dragging it one column further at the same row causes incorrect collision
/// where the nested grid goes UNDER the regular item.
///
/// Setup:
/// - Main grid with: regular (2x2 at 0,0), nested-1 (5x4 at 2,0)
/// - Step 1: Drag regular to (0,4) - below nested-1 - this should work
/// - Step 2: Drag regular to (1,4) - one column right - nested should NOT go under
void main() {
  group('Regular item below nested grid collision', () {
    testWidgets('dragging regular item one column right after placing below nested grid', (tester) async {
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

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: ListenableBuilder(
                listenable: mainController,
                builder: (context, _) {
                  return AutoGrid(
                    id: 'main',
                    controller: mainController,
                    options: const AutoGridOptions(
                      column: 12,
                      margin: mainMargin,
                      minRow: 8,
                    ),
                    children: mainController.nodes.map((node) {
                      Widget child;
                      if (node.id == 'regular') {
                        child = Container(
                          key: const Key('regular-item'),
                          color: Colors.orange.shade100,
                          child: const Center(child: Text('Regular')),
                        );
                      } else if (node.id == 'nested-1') {
                        child = Container(
                          color: Colors.green.shade100,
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
                                children: subController.nodes.map((n) {
                                  return AutoGridItem.fromNode(
                                    node: n,
                                    child: Container(
                                      color: Colors.green.shade200,
                                      child: Text(n.id),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        );
                      } else {
                        child = Container(color: Colors.grey);
                      }
                      return AutoGridItem.fromNode(node: node, child: child);
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial positions
      var regularNode = mainController.getNode('regular')!;
      var nestedNode = mainController.getNode('nested-1')!;
      
      expect(regularNode.x, 0);
      expect(regularNode.y, 0);
      expect(nestedNode.x, 2);
      expect(nestedNode.y, 0);

      // Find regular item and drag it below nested-1 (to y=4)
      final regularItem = find.byKey(const Key('regular-item'));
      expect(regularItem, findsOneWidget);
      
      final regularCenter = tester.getCenter(regularItem);
      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      
      // Calculate cell dimensions
      final cellWidth = (mainGridBox.width) / 12;
      final cellHeight = cellWidth; // Square cells
      
      // Target: (0, 4) - same x, below nested-1
      // Need to move down by 4 cells worth of height
      final target1 = Offset(
        regularCenter.dx, // Keep same x
        regularCenter.dy + cellHeight * 4,  // Move down 4 cells
      );
      
      // Perform drag to (0,4)
      var gesture = await tester.startGesture(regularCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      for (var i = 1; i <= 10; i++) {
        final progress = i / 10;
        await gesture.moveTo(Offset.lerp(regularCenter, target1, progress)!);
        await tester.pump(const Duration(milliseconds: 50));
      }
      
      // Hold at target for a moment to ensure drop registers
      await tester.pump(const Duration(milliseconds: 200));
      
      await gesture.up();
      await tester.pumpAndSettle();

      regularNode = mainController.getNode('regular')!;
      nestedNode = mainController.getNode('nested-1')!;
      
      // Regular should be at y=4 (below nested which is 4 tall)
      expect(regularNode.y, greaterThanOrEqualTo(4), 
          reason: 'Regular should be below nested-1 (y >= 4)');
      // Nested should still be at y=0
      expect(nestedNode.y, 0, reason: 'Nested should stay at y=0');

      // Now drag regular one column to the right
      final regularItemAfter = find.byKey(const Key('regular-item'));
      final regularCenterAfter = tester.getCenter(regularItemAfter);
      
      // Target: one column to the right (x+1)
      final target2 = Offset(
        regularCenterAfter.dx + cellWidth,
        regularCenterAfter.dy,
      );
      
      gesture = await tester.startGesture(regularCenterAfter);
      await tester.pump(const Duration(milliseconds: 100));
      
      for (var i = 1; i <= 10; i++) {
        final progress = i / 10;
        await gesture.moveTo(Offset.lerp(regularCenterAfter, target2, progress)!);
        await tester.pump(const Duration(milliseconds: 50));
      }
      
      await gesture.up();
      await tester.pumpAndSettle();

      regularNode = mainController.getNode('regular')!;
      nestedNode = mainController.getNode('nested-1')!;
      
      // BUG: After moving one column right, nested-1 incorrectly goes UNDER regular
      // Expected: nested-1 stays at y=0, regular stays at y>=4
      // Bug: nested-1 moves to y>=4, regular moves to y=0
      
      expect(nestedNode.y, 0, 
          reason: 'BUG: Nested grid should stay at y=0, not go under regular item');
      expect(regularNode.y, greaterThanOrEqualTo(nestedNode.h),
          reason: 'Regular should stay below nested (y >= nested height)');
    });

    testWidgets('dragging regular item horizontally at row below nested - no collision should occur', (tester) async {
      late AutoGridController mainController;
      late AutoGridController subController;
      
      const double mainMargin = 8;

      mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
          float: true, // Float mode to keep items where placed
        ),
      );
      
      // Setup: regular already below nested (float mode keeps it there)
      // Must set autoPosition: false to prevent engine from moving items
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'regular', x: 0, y: 4, w: 2, h: 2, autoPosition: false);

      subController = AutoGridController(
        options: const AutoGridOptions(
          margin: 4,
          column: 5,
        ),
      );
      subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: ListenableBuilder(
                listenable: mainController,
                builder: (context, _) {
                  return AutoGrid(
                    id: 'main',
                    controller: mainController,
                    options: const AutoGridOptions(
                      column: 12,
                      margin: mainMargin,
                      minRow: 8,
                      float: true,
                    ),
                    children: mainController.nodes.map((node) {
                      Widget child;
                      if (node.id == 'regular') {
                        child = Container(
                          key: const Key('regular-item'),
                          color: Colors.orange.shade100,
                          child: const Center(child: Text('Regular')),
                        );
                      } else if (node.id == 'nested-1') {
                        child = Container(
                          color: Colors.green.shade100,
                          child: ListenableBuilder(
                            listenable: subController,
                            builder: (context, _) {
                              return AutoGrid(
                                id: 'sub1',
                                controller: subController,
                                options: const AutoGridOptions(
                                  margin: 4,
                                  column: 5,
                                ),
                                children: subController.nodes.map((n) {
                                  return AutoGridItem.fromNode(
                                    node: n,
                                    child: Container(
                                      color: Colors.green.shade200,
                                      child: Text(n.id),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        );
                      } else {
                        child = Container(color: Colors.grey);
                      }
                      return AutoGridItem.fromNode(node: node, child: child);
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial positions
      var regularNode = mainController.getNode('regular')!;
      var nestedNode = mainController.getNode('nested-1')!;
      
      expect(regularNode.x, 0);
      expect(regularNode.y, 4, reason: 'Regular should start at y=4 (float mode)');
      expect(nestedNode.x, 2);
      expect(nestedNode.y, 0);

      final regularItem = find.byKey(const Key('regular-item'));
      final regularCenter = tester.getCenter(regularItem);
      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      final cellWidth = mainGridBox.width / 12;
      
      // Target: one column to the right
      final target = Offset(regularCenter.dx + cellWidth, regularCenter.dy);
      
      final gesture = await tester.startGesture(regularCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      for (var i = 1; i <= 10; i++) {
        final progress = i / 10;
        await gesture.moveTo(Offset.lerp(regularCenter, target, progress)!);
        await tester.pump(const Duration(milliseconds: 50));
        
      }
      
      await tester.pump(const Duration(milliseconds: 200));
      
      await gesture.up();
      await tester.pumpAndSettle();

      regularNode = mainController.getNode('regular')!;
      nestedNode = mainController.getNode('nested-1')!;
      
      // No collision should occur - items are on different rows
      expect(nestedNode.y, 0, reason: 'Nested should stay at y=0');
      expect(regularNode.y, 4, reason: 'Regular should stay at y=4');
      expect(regularNode.x, 1, reason: 'Regular should move to x=1');
    });
  });
}
