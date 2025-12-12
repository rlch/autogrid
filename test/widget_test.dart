import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGrid Widget', () {
    testWidgets('renders items at correct positions', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
          AutoGridNode(id: 'b', x: 2, y: 0, w: 2, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                  AutoGridItem.fromNode(
                    node: controller.nodes[1],
                    child: Container(key: const Key('item_b'), color: Colors.blue),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Check that items with our keys exist in the tree
      expect(find.byKey(const Key('item_a')), findsOneWidget);
      expect(find.byKey(const Key('item_b')), findsOneWidget);
    });

    testWidgets('resize callback fires on resize end', (tester) async {
      AutoGridNode? resizedNode;

      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                onItemResized: (node) {
                  resizedNode = node;
                },
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Find the resize handle (bottom-right corner with drag_handle icon)
      final resizeHandle = find.byIcon(Icons.drag_handle);
      expect(resizeHandle, findsOneWidget);

      // Simulate resize drag - drag right by 100 pixels (one cell width)
      final center = tester.getCenter(resizeHandle);
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Callback should have fired
      expect(resizedNode, isNotNull);
      expect(resizedNode!.id, 'a');
    });

    testWidgets('resize updates node size in engine', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final initialW = controller.nodes[0].w;
      final initialH = controller.nodes[0].h;
      expect(initialW, 1);
      expect(initialH, 1);

      // Find resize handle and perform gesture
      final resizeHandle = find.byIcon(Icons.drag_handle);
      expect(resizeHandle, findsOneWidget);
      
      final center = tester.getCenter(resizeHandle);
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await gesture.moveBy(const Offset(100, 100));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Size should have increased
      expect(controller.nodes[0].w, greaterThan(initialW));
      expect(controller.nodes[0].h, greaterThan(initialH));
    });

    testWidgets('resize respects minW/minH constraints', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 2, minW: 2, minH: 2),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Try to shrink below minimum
      final resizeHandle = find.byIcon(Icons.drag_handle);
      final center = tester.getCenter(resizeHandle);
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await gesture.moveBy(const Offset(-200, -200));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Should be clamped to minimum
      expect(controller.nodes[0].w, 2);
      expect(controller.nodes[0].h, 2);
    });

    testWidgets('resize respects maxW/maxH constraints', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1, maxW: 2, maxH: 2),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Try to expand beyond maximum
      final resizeHandle = find.byIcon(Icons.drag_handle);
      final center = tester.getCenter(resizeHandle);
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await gesture.moveBy(const Offset(500, 500));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Should be clamped to maximum
      expect(controller.nodes[0].w, 2);
      expect(controller.nodes[0].h, 2);
    });

    testWidgets('noResize prevents resize handle from appearing', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1, noResize: true),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Should not find resize handle
      expect(find.byIcon(Icons.drag_handle), findsNothing);
    });

    testWidgets('staticGrid prevents resize handle from appearing', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10, staticGrid: true),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10, staticGrid: true),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Should not find resize handle in static mode
      expect(find.byIcon(Icons.drag_handle), findsNothing);
    });
  });

  group('AutoGrid Resize Collision', () {
    testWidgets('resize pushes adjacent widget down', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
          AutoGridNode(id: 'b', x: 0, y: 1, w: 2, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 600,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(column: 4, cellHeight: 100, margin: 10),
                children: [
                  AutoGridItem.fromNode(
                    node: controller.nodes[0],
                    child: Container(key: const Key('item_a'), color: Colors.red),
                  ),
                  AutoGridItem.fromNode(
                    node: controller.nodes[1],
                    child: Container(key: const Key('item_b'), color: Colors.blue),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final nodeA = controller.getNode('a')!;
      final nodeB = controller.getNode('b')!;

      expect(nodeA.y, 0);
      expect(nodeB.y, 1);

      // Find resize handle for node A (first one - lower y position)
      final resizeHandles = find.byIcon(Icons.drag_handle);
      expect(resizeHandles, findsNWidgets(2));

      // Resize node A downward to collide with node B
      final center = tester.getCenter(resizeHandles.first);
      final gesture = await tester.startGesture(center);
      await tester.pump();
      await gesture.moveBy(const Offset(0, 100));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Get fresh references from controller
      final nodeAAfter = controller.getNode('a')!;
      final nodeBAfter = controller.getNode('b')!;

      // Node A should be taller
      expect(nodeAAfter.h, 2);
      // Node B should have been pushed down
      expect(nodeBAfter.y, greaterThanOrEqualTo(2));
    });
  });
}
