// Visual widget test for nested-to-parent drop rendering bug
// This test verifies the VISUAL presence of dropped widgets, not just API state
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Nested drop visual rendering', () {
    testWidgets('dropped widget is VISUALLY rendered in parent grid', (tester) async {
      // Setup exactly like nested_grid_example.dart
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      
      final subController1 = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );
      
      // Add items to sub-grid
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
      
      // Track what onExternalDrop was called with
      String? droppedId;
      AutoGridNode? droppedNode;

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
                      margin: 8,
                      cellHeight: 50,
                      minRow: 6,
                    ),
                    acceptExternalDrag: true,
                    acceptWidgets: true,
                    onExternalDrop: (data, node) {
                      debugPrint('MAIN onExternalDrop: ${data.id} at (${node.x}, ${node.y})');
                      droppedId = data.id;
                      droppedNode = node;
                      // Return the widget - THIS IS THE KEY PART
                      // AutoGrid should render this widget!
                      return Container(
                        key: Key('dropped-${data.id}'),
                        color: Colors.green,
                        child: Center(
                          child: Text(
                            'DROPPED: ${data.id}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      );
                    },
                    children: [
                      // Nested grid container
                      AutoGridItem(
                        id: 'nested-container',
                        x: 0,
                        y: 0,
                        w: 6,
                        h: 4,
                        child: Container(
                          color: Colors.purple.shade100,
                          child: ListenableBuilder(
                            listenable: subController1,
                            builder: (context, _) {
                              return AutoGrid(
                                id: 'sub1',
                                controller: subController1,
                                options: const AutoGridOptions(
                                  column: 4,
                                  margin: 4,
                                  cellHeight: 40,
                                ),
                                acceptExternalDrag: true,
                                acceptWidgets: true,
                                children: subController1.nodes.map((node) {
                                  return AutoGridItem.fromNode(
                                    node: node,
                                    child: Container(
                                      key: Key('sub-${node.id}'),
                                      color: Colors.orange,
                                      child: Center(
                                        child: Text(node.id),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ),
                      ),
                      // Regular item
                      AutoGridItem(
                        id: 'regular',
                        x: 6,
                        y: 0,
                        w: 6,
                        h: 2,
                        child: Container(
                          key: const Key('regular-item'),
                          color: Colors.blue,
                          child: const Center(child: Text('Regular')),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify initial state - VISUAL check
      expect(find.text('s1-0'), findsOneWidget, reason: 'Sub-item s1-0 should be visible');
      expect(find.text('s1-1'), findsOneWidget, reason: 'Sub-item s1-1 should be visible');
      expect(find.text('Regular'), findsOneWidget, reason: 'Regular item should be visible');
      expect(find.text('DROPPED: s1-0'), findsNothing, reason: 'No dropped widget yet');
      
      // API state check
      expect(mainController.nodes.length, equals(2), reason: 'Main has 2 nodes initially');
      expect(subController1.nodes.length, equals(2), reason: 'Sub has 2 nodes initially');

      // Find the sub-grid item to drag
      final subItemFinder = find.text('s1-0');
      final subItemCenter = tester.getCenter(subItemFinder);
      
      // Target: empty space in parent grid below nested container (y=4)
      // Main grid is 800px wide, 12 columns => cellWidth = 66.67px
      // cellHeight = 50px, so row 4 starts at y = 4 * 50 = 200px
      // Target center at (100, 250) for cell (1, 4)
      const targetPosition = Offset(100, 350);

      debugPrint('=== STARTING DRAG ===');
      debugPrint('From: $subItemCenter');
      debugPrint('To: $targetPosition');
      debugPrint('Main nodes before: ${mainController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');
      debugPrint('Sub nodes before: ${subController1.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');

      // Perform the drag
      final gesture = await tester.startGesture(subItemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Move to target
      await gesture.moveTo(targetPosition);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Release
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('=== AFTER DROP ===');
      debugPrint('droppedId: $droppedId');
      debugPrint('droppedNode: ${droppedNode?.x}, ${droppedNode?.y}');
      debugPrint('Main nodes after: ${mainController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');
      debugPrint('Sub nodes after: ${subController1.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');

      // Verify API state changed correctly
      expect(droppedId, equals('s1-0'), reason: 'onExternalDrop should be called with s1-0');
      expect(mainController.nodes.length, equals(3), reason: 'Main should have 3 nodes (2 original + 1 dropped)');
      expect(subController1.nodes.length, equals(1), reason: 'Sub should have 1 node (original was removed)');
      
      // THE CRITICAL TEST: Verify the dropped widget is VISUALLY RENDERED
      // This is what fails in the real app - node is in engine but widget is invisible
      expect(
        find.text('DROPPED: s1-0'),
        findsOneWidget,
        reason: 'Dropped widget should be VISUALLY VISIBLE! '
                'The widget returned by onExternalDrop must be rendered by AutoGrid.',
      );
      
      // Also verify using the Key we assigned
      expect(
        find.byKey(const Key('dropped-s1-0')),
        findsOneWidget,
        reason: 'Widget with key dropped-s1-0 should exist in widget tree',
      );

      mainController.dispose();
      subController1.dispose();
    });

    testWidgets('multiple drops render all widgets visually', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );
      
      final subController = AutoGridController(
        options: const AutoGridOptions(column: 2),
      );
      
      subController.addWidget(id: 'item-1', x: 0, y: 0, w: 1, h: 1);
      subController.addWidget(id: 'item-2', x: 1, y: 0, w: 1, h: 1);
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: ListenableBuilder(
                listenable: mainController,
                builder: (context, _) {
                  return AutoGrid(
                    id: 'main',
                    controller: mainController,
                    options: const AutoGridOptions(
                      column: 4,
                      margin: 10,
                      cellHeight: 100,
                    ),
                    acceptExternalDrag: true,
                    acceptWidgets: true,
                    onExternalDrop: (data, node) {
                      return Container(
                        key: Key('dropped-${data.id}'),
                        color: Colors.green,
                        child: Text('Dropped: ${data.id}'),
                      );
                    },
                    children: [
                      AutoGridItem(
                        id: 'nested',
                        x: 0,
                        y: 0,
                        w: 2,
                        h: 2,
                        child: Container(
                          color: Colors.purple.shade100,
                          child: ListenableBuilder(
                            listenable: subController,
                            builder: (context, _) {
                              return AutoGrid(
                                id: 'sub',
                                controller: subController,
                                options: const AutoGridOptions(
                                  column: 2,
                                  margin: 5,
                                  cellHeight: 50,
                                ),
                                children: subController.nodes.map((node) {
                                  return AutoGridItem.fromNode(
                                    node: node,
                                    child: Container(
                                      color: Colors.orange,
                                      child: Text(node.id),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(find.text('item-1'), findsOneWidget);
      expect(find.text('item-2'), findsOneWidget);

      // Drag first item
      final item1Center = tester.getCenter(find.text('item-1'));
      final target1 = const Offset(300, 50); // Right side of main grid
      
      final gesture1 = await tester.startGesture(item1Center);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture1.moveTo(target1);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture1.up();
      await tester.pumpAndSettle();

      // Verify first drop is visible
      expect(find.text('Dropped: item-1'), findsOneWidget, 
          reason: 'First dropped item should be visible');

      // Drag second item
      final item2Center = tester.getCenter(find.text('item-2'));
      final target2 = const Offset(300, 150); // Below first drop
      
      final gesture2 = await tester.startGesture(item2Center);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture2.moveTo(target2);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture2.up();
      await tester.pumpAndSettle();

      // Verify both drops are visible
      expect(find.text('Dropped: item-1'), findsOneWidget, 
          reason: 'First dropped item should still be visible');
      expect(find.text('Dropped: item-2'), findsOneWidget, 
          reason: 'Second dropped item should be visible');

      mainController.dispose();
      subController.dispose();
    });
  });
}
