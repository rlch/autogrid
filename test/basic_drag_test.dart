import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Basic drag functionality', () {
    testWidgets('can drag item in simple AutoGrid', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'item1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      AutoGridNode? movedNode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, margin: 10),
                draggable: true,
                onItemMoved: (node) => movedNode = node,
                children: controller.nodes.map((node) => AutoGridItem.fromNode(
                  node: node,
                  child: Container(
                    color: Colors.blue,
                    child: Text(node.id),
                  ),
                )).toList(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(controller.getNode('item1')?.x, equals(0));

      // Find and drag the item
      final itemFinder = find.text('item1');
      final itemCenter = tester.getCenter(itemFinder);
      final targetOffset = itemCenter + const Offset(200, 0); // Move right 2 cells

      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetOffset);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(movedNode, isNotNull, reason: 'onItemMoved should be called');
      expect(controller.getNode('item1')?.x, greaterThan(0),
          reason: 'Item should have moved right');
    });

    testWidgets('can drop external item into AutoGrid', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      int dropCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                // External draggable
                AutoGridDraggable(
                  data: const AutoGridDragData(id: 'ext', w: 1, h: 1),
                  feedback: Container(width: 50, height: 50, color: Colors.red),
                  child: Container(
                    width: 100,
                    height: 50,
                    color: Colors.blue,
                    child: const Text('External'),
                  ),
                ),
                // Grid
                Expanded(
                  child: SizedBox(
                    height: 400,
                    child: AutoGrid(
                      controller: controller,
                      options: const AutoGridOptions(column: 4, margin: 10),
                      acceptExternalDrag: true,
                      onExternalDrop: (data, node) {
                        dropCount++;
                        return Container(color: Colors.green);
                      },
                      children: [],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(controller.nodes.length, equals(0));

      // Drag external item into grid
      final dragSource = tester.getCenter(find.text('External'));
      final gridCenter = tester.getCenter(find.byType(AutoGrid));

      final gesture = await tester.startGesture(dragSource);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(gridCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(dropCount, equals(1), reason: 'onExternalDrop should be called');
      expect(controller.nodes.length, equals(1), reason: 'Item should be added');
    });

    testWidgets('can drag item in AutoGridSubGrid (standalone)', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'sub1', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      AutoGridNode? movedNode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGridSubGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, margin: 10),
                onItemMoved: (node) => movedNode = node,
                childBuilder: (node) => Container(
                  color: Colors.blue,
                  child: Text(node.id),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(controller.getNode('sub1')?.x, equals(0));

      final itemFinder = find.text('sub1');
      final itemCenter = tester.getCenter(itemFinder);
      final targetOffset = itemCenter + const Offset(200, 0);

      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetOffset);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(movedNode, isNotNull, reason: 'onItemMoved should be called');
      expect(controller.getNode('sub1')?.x, greaterThan(0),
          reason: 'Item should have moved');
    });

    testWidgets('can drop external into AutoGridSubGrid (standalone)', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [],
      );

      int dropCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                AutoGridDraggable(
                  data: const AutoGridDragData(id: 'ext', w: 1, h: 1),
                  feedback: Container(width: 50, height: 50, color: Colors.red),
                  child: Container(
                    width: 100,
                    height: 50,
                    color: Colors.blue,
                    child: const Text('External'),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 400,
                    child: AutoGridSubGrid(
                      controller: controller,
                      options: const AutoGridOptions(column: 4, margin: 10),
                      acceptExternalDrag: true,
                      onExternalDrop: (data, node) {
                        dropCount++;
                        return Container(color: Colors.green);
                      },
                      childBuilder: (node) => Container(color: Colors.blue),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final dragSource = tester.getCenter(find.text('External'));
      final gridCenter = tester.getCenter(find.byType(AutoGridSubGrid));

      final gesture = await tester.startGesture(dragSource);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(gridCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(dropCount, equals(1), reason: 'onExternalDrop should be called');
      expect(controller.nodes.length, equals(1));
    });
  });
}
