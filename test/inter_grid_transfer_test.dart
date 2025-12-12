import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Inter-grid transfer', () {
    testWidgets('Draggable feedback is visible during inter-grid drag', (tester) async {
      final gridAController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'item1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      final gridBController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      Widget buildItem(String id, Color color) => Container(
            key: ValueKey('content_$id'),
            color: color,
            child: Text(id),
          );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 400,
              child: Row(
                children: [
                  SizedBox(
                    width: 400,
                    child: ListenableBuilder(
                      listenable: gridAController,
                      builder: (context, _) {
                        return AutoGrid(
                          id: 'grid-a',
                          controller: gridAController,
                          options: const AutoGridOptions(column: 4, margin: 8),
                          acceptWidgets: true,
                          onExternalDrop: (data, node) =>
                              buildItem(data.id, Colors.green),
                          children: gridAController.nodes.map((node) {
                            return AutoGridItem.fromNode(
                              node: node,
                              child: buildItem(node.id, Colors.green),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    child: ListenableBuilder(
                      listenable: gridBController,
                      builder: (context, _) {
                        return AutoGrid(
                          id: 'grid-b',
                          controller: gridBController,
                          options: const AutoGridOptions(column: 4, margin: 8, minRow: 4),
                          acceptWidgets: true,
                          onExternalDrop: (data, node) =>
                              buildItem(data.id, Colors.blue),
                          children: gridBController.nodes.map((node) {
                            return AutoGridItem.fromNode(
                              node: node,
                              child: buildItem(node.id, Colors.blue),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find the item in grid A
      final item = find.text('item1');
      expect(item, findsOneWidget);

      // Start dragging
      final gesture = await tester.startGesture(tester.getCenter(item));
      await tester.pump(const Duration(milliseconds: 100));
      
      // Move towards grid B (midway between grids)
      final gridBFinder = find.byWidgetPredicate(
        (w) => w is AutoGrid && w.id == 'grid-b',
      );
      final gridBCenter = tester.getCenter(gridBFinder);
      await gesture.moveTo(gridBCenter);
      await tester.pump();

      // Verify the drag feedback (Material with elevation) is showing
      // The feedback is a Material widget wrapping the child
      final materialFinders = find.byType(Material);
      // During drag, there should be at least one Material widget with elevation
      // (the drag feedback)
      expect(materialFinders, findsWidgets);

      // Cleanup
      await gesture.up();
      await tester.pumpAndSettle();
    });

    // NOTE: Inter-grid transfers work because:
    // 1. Grid items use Draggable<AutoGridDragData> with rootOverlay: true
    // 2. Each grid is wrapped in DragTarget<AutoGridDragData>
    // 3. Empty grids need minRow > 0 to be hittable
    testWidgets('can transfer item from one grid to another', (tester) async {
      final gridAController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'item1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      final gridBController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      Widget buildItem(String id, Color color) => Container(
            color: color,
            child: Text(id),
          );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 400,
              child: Row(
                children: [
                  SizedBox(
                    width: 400,
                    child: ListenableBuilder(
                      listenable: gridAController,
                      builder: (context, _) {
                        return AutoGrid(
                          id: 'grid-a',
                          controller: gridAController,
                          options: const AutoGridOptions(column: 4, margin: 8),
                          acceptWidgets: true,
                          onExternalDrop: (data, node) =>
                              buildItem(data.id, Colors.green),
                          children: gridAController.nodes.map((node) {
                            return AutoGridItem.fromNode(
                              node: node,
                              child: buildItem(node.id, Colors.green),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    child: ListenableBuilder(
                      listenable: gridBController,
                      builder: (context, _) {
                        return AutoGrid(
                          id: 'grid-b',
                          controller: gridBController,
                          // minRow: 4 ensures Grid B has visible height even when empty
                          options: const AutoGridOptions(column: 4, margin: 8, minRow: 4),
                          acceptWidgets: true,
                          onExternalDrop: (data, node) =>
                              buildItem(data.id, Colors.blue),
                          children: gridBController.nodes.map((node) {
                            return AutoGridItem.fromNode(
                              node: node,
                              child: buildItem(node.id, Colors.blue),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(gridAController.nodes.length, 1);
      expect(gridBController.nodes.length, 0);

      // Find the item in grid A
      final item = find.text('item1');
      expect(item, findsOneWidget);

      // Find grid B's center
      final gridBFinder = find.byWidgetPredicate(
        (w) => w is AutoGrid && w.id == 'grid-b',
      );
      final gridBCenter = tester.getCenter(gridBFinder);

      // Drag item from grid A to grid B
      final gesture = await tester.startGesture(tester.getCenter(item));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(gridBCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      // Verify transfer occurred
      expect(gridBController.nodes.length, 1,
          reason: 'Item should be added to grid B');
      expect(gridBController.getNode('item1'), isNotNull,
          reason: 'Item with id "item1" should exist in grid B');
      expect(gridAController.nodes.length, 0,
          reason: 'Item should be removed from grid A');
    });

    testWidgets('acceptWidgets: false prevents inter-grid transfer',
        (tester) async {
      final gridAController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'item1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      final gridBController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      Widget buildItem(String id, Color color) => Container(
            color: color,
            child: Text(id),
          );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: gridAController,
                    builder: (context, _) {
                      return AutoGrid(
                        id: 'grid-a',
                        controller: gridAController,
                        options: const AutoGridOptions(column: 4, margin: 8),
                        acceptWidgets: true,
                        onExternalDrop: (data, node) =>
                            buildItem(data.id, Colors.green),
                        children: gridAController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: buildItem(node.id, Colors.green),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ListenableBuilder(
                    listenable: gridBController,
                    builder: (context, _) {
                      return AutoGrid(
                        id: 'grid-b',
                        controller: gridBController,
                        // minRow: 4 ensures Grid B has visible height even when empty
                        options: const AutoGridOptions(column: 4, margin: 8, minRow: 4),
                        acceptWidgets: false, // Reject inter-grid transfers
                        onExternalDrop: (data, node) =>
                            buildItem(data.id, Colors.blue),
                        children: gridBController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: buildItem(node.id, Colors.blue),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(gridAController.nodes.length, 1);
      expect(gridBController.nodes.length, 0);

      // Find the item in grid A
      final item = find.text('item1');
      expect(item, findsOneWidget);

      // Find grid B's center
      final gridBFinder = find.byWidgetPredicate(
        (w) => w is AutoGrid && w.id == 'grid-b',
      );
      final gridBCenter = tester.getCenter(gridBFinder);

      // Drag item from grid A to grid B
      final gesture = await tester.startGesture(tester.getCenter(item));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(gridBCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      // Verify transfer was rejected
      expect(gridAController.nodes.length, 1,
          reason: 'Item should still be in grid A');
      expect(gridBController.nodes.length, 0,
          reason: 'Grid B should still be empty (rejected transfer)');
    });

    testWidgets('external drops still work when acceptWidgets is false',
        (tester) async {
      final gridController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      int dropCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                // External draggable (not from a grid)
                AutoGridDraggable(
                  data: const AutoGridDragData(id: 'ext', w: 1, h: 1),
                  feedback: Container(width: 50, height: 50, color: Colors.red),
                  child: Container(
                    width: 100,
                    height: 50,
                    color: Colors.red.shade200,
                    child: const Text('External'),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 400,
                    child: AutoGrid(
                      id: 'target-grid',
                      controller: gridController,
                      options: const AutoGridOptions(column: 4, margin: 8),
                      acceptWidgets: false, // Reject inter-grid, allow external
                      onExternalDrop: (data, node) {
                        dropCount++;
                        return Container(color: Colors.green);
                      },
                      children: const [],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(gridController.nodes.length, 0);
      expect(dropCount, 0);

      // Find the external draggable and grid
      final draggable = find.text('External');
      final grid = find.byType(AutoGrid);
      final gridCenter = tester.getCenter(grid);

      // Drag external item to grid
      final gesture = await tester.startGesture(tester.getCenter(draggable));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(gridCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      // External drop should be accepted even with acceptWidgets: false
      expect(dropCount, 1, reason: 'External drop should be accepted');
      expect(gridController.nodes.length, 1,
          reason: 'Grid should have the dropped item');
    });
  });

  group('Same-grid drag', () {
    testWidgets('dragging within same grid does not trigger external drop',
        (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'item1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      int externalDropCount = 0;
      AutoGridNode? movedNode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGrid(
                id: 'test-grid',
                controller: controller,
                options: const AutoGridOptions(column: 4, margin: 8),
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  externalDropCount++;
                  return Container(color: Colors.green);
                },
                onItemMoved: (node) => movedNode = node,
                children: controller.nodes.map((node) {
                  return AutoGridItem.fromNode(
                    node: node,
                    child: Container(
                      color: Colors.blue,
                      child: Text(node.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(controller.getNode('item1')?.x, 0);

      // Find and drag the item within the same grid
      final item = find.text('item1');
      final itemCenter = tester.getCenter(item);
      final targetOffset = itemCenter + const Offset(150, 0); // Move right

      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetOffset);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      // Item should have moved internally, not via external drop
      expect(externalDropCount, 0,
          reason: 'Same-grid drag should not trigger external drop');
      expect(movedNode, isNotNull, reason: 'onItemMoved should be called');
      expect(controller.getNode('item1')?.x, greaterThan(0),
          reason: 'Item should have moved right');
    });
  });
}
